// codecbench: decode one video file through Android's codec stack (AMediaExtractor + AMediaCodec, output into an
// AImageReader surface = the gralloc path of real playback, without the display) and report the decoder used,
// frames, fps, and in paced mode how many frames came out later than their presentation time.
//   codecbench FILE [fast|paced] [seconds]      (2026-12-07, HY450 format survey)
//   CODECBENCH_PRIVATE=1 (env, fast/paced): PRIVATE-format GPU+composer consumer (no CPU usage), as on screen.
//   CODECBENCH_DUMP=N:/path.yuv (env, any mode; 2026-12-08): write output frame N's visible picture as raw
//     I420 (prints "DUMP WxH path") for a visual check, e.g. ffmpeg -f rawvideo -pix_fmt yuv420p -s WxH.
//   codecbench FILE check [seconds] [seek]      (2026-12-07, V2 zero-copy): hash every output frame's visible
//     pixels (FRAME lines + an overall HASH) to compare decoder paths bit for bit; "seek" flushes after 90
//     input samples and seeks back to 1 s (previous sync sample), testing flush + seek.
// Built with NDK r30: see build.sh. Runs as shell; needs no app or player.
#include <dlfcn.h>
#include <fcntl.h>
#include <media/NdkImageReader.h>
#include <media/NdkMediaCodec.h>
#include <media/NdkMediaExtractor.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static int64_t now_us(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (int64_t)ts.tv_sec * 1000000 + ts.tv_nsec / 1000;
}

static int check_mode;
static uint64_t total_hash = 1469598103934665603ULL;
static int hashed;

// FNV-1a over the visible luma and chroma samples (independent of strides and buffer padding)
static uint64_t hash_image(AImage *img) {
    uint64_t h = 1469598103934665603ULL;
    AImageCropRect crop;
    int32_t w = 0, ht = 0;
    if (AImage_getCropRect(img, &crop) != AMEDIA_OK) {
        AImage_getWidth(img, &w); AImage_getHeight(img, &ht);
        crop.left = 0; crop.top = 0; crop.right = w; crop.bottom = ht;
    }
    for (int p = 0; p < 3; p++) {
        uint8_t *data; int len; int32_t rs, ps;
        if (AImage_getPlaneData(img, p, &data, &len) != AMEDIA_OK) return 0;
        AImage_getPlaneRowStride(img, p, &rs);
        AImage_getPlanePixelStride(img, p, &ps);
        int sub = p ? 2 : 1;
        for (int y = crop.top / sub; y < crop.bottom / sub; y++) {
            const uint8_t *row = data + (size_t)y * rs;
            for (int x = crop.left / sub; x < crop.right / sub; x++) {
                h ^= row[(size_t)x * ps];
                h *= 1099511628211ULL;
            }
        }
    }
    return h;
}

static int dumped_frames;

static void dump_image(AImage *img, int index) {
    const char *env = getenv("CODECBENCH_DUMP");
    char *colon;
    if (!env || atoi(env) != index || !(colon = strchr(env, ':'))) return;
    AImageCropRect crop;
    int32_t w = 0, ht = 0;
    AImage_getWidth(img, &w); AImage_getHeight(img, &ht);
    if (AImage_getCropRect(img, &crop) != AMEDIA_OK) {
        crop.left = 0; crop.top = 0; crop.right = w; crop.bottom = ht;
    }
    FILE *f = fopen(colon + 1, "wb");
    if (!f) return;
    for (int p = 0; p < 3; p++) {
        uint8_t *data; int len; int32_t rs, ps;
        if (AImage_getPlaneData(img, p, &data, &len) != AMEDIA_OK) break;
        AImage_getPlaneRowStride(img, p, &rs);
        AImage_getPlanePixelStride(img, p, &ps);
        int sub = p ? 2 : 1;
        for (int y = crop.top / sub; y < crop.bottom / sub; y++)
            for (int x = crop.left / sub; x < crop.right / sub; x++)
                fputc(data[(size_t)y * rs + (size_t)x * ps], f);
    }
    fclose(f);
    printf("DUMP %dx%d %s (frame %d, buffer %dx%d)\n", crop.right - crop.left, crop.bottom - crop.top,
           colon + 1, index, w, ht);
}

static void drain_images(AImageReader *r) {
    AImage *img;
    while (AImageReader_acquireNextImage(r, &img) == AMEDIA_OK) {
        dump_image(img, dumped_frames++);
        if (check_mode) {
            int64_t ts = 0;
            AImage_getTimestamp(img, &ts);
            uint64_t h = hash_image(img);
            printf("FRAME %d pts_us=%lld hash=%016llx\n", hashed++, (long long)(ts / 1000), (unsigned long long)h);
            total_hash = (total_hash ^ h) * 1099511628211ULL;
        }
        AImage_delete(img);
    }
}

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "usage: %s FILE [fast|paced] [seconds]\n", argv[0]);
        return 2;
    }
    // codec callbacks (onWorkDone) arrive over binder: without a thread pool no output ever comes back
    // (ABinderProcess_* is not in the public NDK headers/stubs: looked up in the device's libbinder_ndk.so)
    void *bnd = dlopen("libbinder_ndk.so", RTLD_NOW);
    bool (*set_max)(uint32_t) = bnd ? dlsym(bnd, "ABinderProcess_setThreadPoolMaxThreadCount") : NULL;
    void (*start_pool)(void) = bnd ? dlsym(bnd, "ABinderProcess_startThreadPool") : NULL;
    if (set_max) set_max(2);
    if (start_pool) start_pool(); else fprintf(stderr, "no binder thread pool: codec output will not arrive\n");
    int paced = argc > 2 && !strcmp(argv[2], "paced");
    check_mode = argc > 2 && !strcmp(argv[2], "check");
    int64_t limit_us = (argc > 3 ? atoi(argv[3]) : 0) * 1000000LL;
    int do_seek = argc > 4 && !strcmp(argv[4], "seek");
    int queued = 0, seeked = 0;

    int fd = open(argv[1], O_RDONLY);
    if (fd < 0) { perror("open"); return 1; }
    struct stat st;
    fstat(fd, &st);
    AMediaExtractor *ex = AMediaExtractor_new();
    if (AMediaExtractor_setDataSourceFd(ex, fd, 0, st.st_size) != AMEDIA_OK) { fprintf(stderr, "extractor failed\n"); return 1; }

    int track = -1; const char *mime = NULL; AMediaFormat *fmt = NULL;
    for (size_t i = 0; i < AMediaExtractor_getTrackCount(ex); i++) {
        AMediaFormat *f = AMediaExtractor_getTrackFormat(ex, i);
        const char *m;
        if (AMediaFormat_getString(f, AMEDIAFORMAT_KEY_MIME, &m) && !strncmp(m, "video/", 6)) {
            track = (int)i; mime = m; fmt = f; break;
        }
        AMediaFormat_delete(f);
    }
    if (track < 0) { fprintf(stderr, "no video track\n"); return 1; }
    int32_t w = 0, h = 0;
    AMediaFormat_getInt32(fmt, AMEDIAFORMAT_KEY_WIDTH, &w);
    AMediaFormat_getInt32(fmt, AMEDIAFORMAT_KEY_HEIGHT, &h);
    AMediaExtractor_selectTrack(ex, track);
    // test clips with noise have keyframes > 1 MB (VP8 1080p: 1.16 MB); the codec's default input buffer is 1 MB
    int32_t maxin = 0;
    if (!AMediaFormat_getInt32(fmt, AMEDIAFORMAT_KEY_MAX_INPUT_SIZE, &maxin) || maxin < 4 * 1024 * 1024)
        AMediaFormat_setInt32(fmt, AMEDIAFORMAT_KEY_MAX_INPUT_SIZE, 4 * 1024 * 1024);

    AImageReader *reader;
    // CODECBENCH_PRIVATE=1 (2026-12-12, AFBC): a GPU consumer like SurfaceFlinger's (PRIVATE format, no CPU
    // usage), so the decoder may hand out buffers the CPU cannot read (AFBC); not with check (hashes need CPU).
    const char *priv = getenv("CODECBENCH_PRIVATE");
    int private_mode = priv && atoi(priv) && !check_mode;
    if (AImageReader_newWithUsage(w, h, private_mode ? AIMAGE_FORMAT_PRIVATE : AIMAGE_FORMAT_YUV_420_888,
                                  private_mode ? (AHARDWAREBUFFER_USAGE_GPU_SAMPLED_IMAGE |
                                                  AHARDWAREBUFFER_USAGE_COMPOSER_OVERLAY) :
                                  check_mode ? AHARDWAREBUFFER_USAGE_CPU_READ_OFTEN : AHARDWAREBUFFER_USAGE_CPU_READ_RARELY,
                                  6, &reader) != AMEDIA_OK) {
        fprintf(stderr, "image reader failed\n"); return 1;
    }
    ANativeWindow *win;
    AImageReader_getWindow(reader, &win);

    AMediaCodec *codec = AMediaCodec_createDecoderByType(mime);
    if (!codec) { printf("RESULT mime=%s %dx%d decoder=NONE\n", mime, w, h); return 1; }
    char *name = NULL;
    AMediaCodec_getName(codec, &name);
    if (AMediaCodec_configure(codec, fmt, win, NULL, 0) != AMEDIA_OK || AMediaCodec_start(codec) != AMEDIA_OK) {
        printf("RESULT mime=%s %dx%d decoder=%s CONFIGURE_FAILED\n", mime, w, h, name ? name : "?");
        return 1;
    }

    int in_eos = 0, out_eos = 0, frames = 0, late = 0;
    int64_t t0 = now_us(), first_pts = -1, max_late = 0;
    while (!out_eos) {
        if (!in_eos && do_seek && !seeked && queued == 90) {
            // flush the codec mid-stream and go back to 1 s (previous sync sample)
            seeked = 1;
            drain_images(reader);
            AMediaCodec_flush(codec);
            AMediaExtractor_seekTo(ex, first_pts + 1000000, AMEDIAEXTRACTOR_SEEK_PREVIOUS_SYNC);
            if (check_mode) printf("SEEK to_us=%lld\n", (long long)AMediaExtractor_getSampleTime(ex));
        }
        if (!in_eos) {
            ssize_t ii = AMediaCodec_dequeueInputBuffer(codec, 2000);
            if (ii >= 0) {
                size_t cap;
                uint8_t *buf = AMediaCodec_getInputBuffer(codec, ii, &cap);
                ssize_t n = AMediaExtractor_readSampleData(ex, buf, cap);
                int64_t pts = AMediaExtractor_getSampleTime(ex);
                if (n < 0 && pts >= 0)
                    fprintf(stderr, "sample at %lld us larger than the input buffer (%zu bytes)\n", (long long)pts, cap);
                if (n < 0 || (limit_us && first_pts >= 0 && pts - first_pts > limit_us)) {
                    AMediaCodec_queueInputBuffer(codec, ii, 0, 0, 0, AMEDIACODEC_BUFFER_FLAG_END_OF_STREAM);
                    in_eos = 1;
                } else {
                    if (first_pts < 0) first_pts = pts;
                    AMediaCodec_queueInputBuffer(codec, ii, 0, n, pts, 0);
                    AMediaExtractor_advance(ex);
                    queued++;
                }
            }
        }
        AMediaCodecBufferInfo info;
        ssize_t oi = AMediaCodec_dequeueOutputBuffer(codec, &info, 2000);
        if (oi >= 0) {
            if (info.flags & AMEDIACODEC_BUFFER_FLAG_END_OF_STREAM) out_eos = 1;
            if (info.size > 0 || !(info.flags & AMEDIACODEC_BUFFER_FLAG_END_OF_STREAM)) {
                if (paced) {
                    int64_t due = t0 + (info.presentationTimeUs - first_pts) + 100000;  // 100 ms startup slack
                    int64_t t = now_us();
                    if (t > due) { late++; if (t - due > max_late) max_late = t - due; }
                    else usleep(due - t);
                }
                frames++;
            }
            AMediaCodec_releaseOutputBuffer(codec, oi, true);
            drain_images(reader);
        }
        drain_images(reader);
    }
    double secs = (now_us() - t0) / 1e6;
    printf("RESULT mime=%s %dx%d decoder=%s mode=%s frames=%d secs=%.2f fps=%.1f late=%d max_late_ms=%lld\n",
           mime, w, h, name ? name : "?", paced ? "paced" : "fast", frames, secs, frames / secs, late,
           (long long)(max_late / 1000));
    if (check_mode)
        printf("HASH frames=%d total=%016llx\n", hashed, (unsigned long long)total_hash);
    AMediaCodec_stop(codec);
    AMediaCodec_delete(codec);
    AImageReader_delete(reader);
    AMediaExtractor_delete(ex);
    close(fd);
    return 0;
}
