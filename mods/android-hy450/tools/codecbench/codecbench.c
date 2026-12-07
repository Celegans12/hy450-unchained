// codecbench: decode one video file through Android's codec stack (AMediaExtractor + AMediaCodec, output into an
// AImageReader surface = the gralloc path of real playback, without the display) and report the decoder used,
// frames, fps, and in paced mode how many frames came out later than their presentation time.
//   codecbench FILE [fast|paced] [seconds]      (2026-12-07, HY450 format survey)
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

static void drain_images(AImageReader *r) {
    AImage *img;
    while (AImageReader_acquireNextImage(r, &img) == AMEDIA_OK) AImage_delete(img);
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
    int64_t limit_us = (argc > 3 ? atoi(argv[3]) : 0) * 1000000LL;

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
    if (AImageReader_newWithUsage(w, h, AIMAGE_FORMAT_YUV_420_888, AHARDWAREBUFFER_USAGE_CPU_READ_RARELY, 6, &reader) != AMEDIA_OK) {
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
    AMediaCodec_stop(codec);
    AMediaCodec_delete(codec);
    AImageReader_delete(reader);
    AMediaExtractor_delete(ex);
    close(fd);
    return 0;
}
