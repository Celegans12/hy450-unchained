#!/usr/bin/env python3
# AFBC capture format for cedrus (kernel patch 0940): HEVC 8-bit decodes straight into an AFBC capture buffer
# (the picture is also the reference), plus a check mode (1:1 linear secondary into a per-buffer shadow, FNV-1a
# hash per frame in dmesg, optional dump of one frame through sysfs). Base: cedrus-0924 dir (0922+0923+0925).
# Run in WSL: python3 02_cedrus_edit.py <cedrus dir>
import sys, os
d = sys.argv[1].rstrip('/') + '/'

def ed(f, old, new, count=1):
    p = d + f
    s = open(p).read()
    n = s.count(old)
    assert n == count, (f, n, old[:80])
    open(p, 'w').write(s.replace(old, new))

open(d + 'hy450-afbc.h', 'w').write(r'''/* SPDX-License-Identifier: GPL-2.0 */
/*
 * HY450 private V4L2 capture format of the H713 video engine (cedrus): the
 * engine's own Arm AFBC frame, as the vendor's libawh265/libfbm write it for
 * H.265 8-bit and as the H713 display (AFBD video source, compressed mode)
 * and the stock hardware composer consume it.
 *
 *  - Arm AFBC, YUV420 8-bit, 16x16 superblocks, sparse body layout, one plane
 *    (DRM_FORMAT_YUV420_8BIT with an AFBC 16x16 | SPARSE modifier);
 *  - header array at the buffer start, 16 bytes per superblock, the body
 *    offsets in the headers are relative to the buffer start;
 *  - the picture starts FOUR ROWS DOWN (vendor header top_crop = 4): the
 *    frame covers (height + 4) rows, and a consumer crops 4 rows at the top;
 *  - sizeimage = DIV_ROUND_UP(w, 16) * DIV_ROUND_UP(h + 4, 16) * 400 + 0x420
 *    (16 header + 384 body bytes per superblock, the vendor FBM size);
 *    bytesperline is 0.
 *
 * Offered on CAPTURE only for 8-bit H.265 without crop or scaling.
 */
#ifndef _HY450_AFBC_H_
#define _HY450_AFBC_H_

#include <linux/videodev2.h>

#define V4L2_PIX_FMT_SUNXI_AFBC8	v4l2_fourcc('S', 'X', 'A', '8')
#define HY450_AFBC_TOP_CROP		4

#endif
''')

# ---------------------------------------------------------------- cedrus.h
ed('cedrus.h', '#define CEDRUS_NAME\t\t\t"cedrus"', '''#include "hy450-afbc.h"

#define CEDRUS_NAME\t\t\t"cedrus"''')

ed('cedrus.h', '''	unsigned long			recon_attrs;

	union {''', '''	unsigned long			recon_attrs;

	/*
	 * AFBC capture check (sunxi_cedrus.afbc_check=1): the engine also
	 * writes the picture 1:1 as linear NV12 into this shadow, and the
	 * driver hashes it when the buffer is dequeued.
	 */
	void				*afbc_chk;
	dma_addr_t			afbc_chk_dma;
	size_t				afbc_chk_size;
	bool				afbc_chk_pending;

	union {''')

ed('cedrus.h', '''	bool				afbc_recon;
	void				*afbc_aux;''', '''	bool				afbc_recon;
	/*
	 * The CAPTURE format is V4L2_PIX_FMT_SUNXI_AFBC8: the capture buffer
	 * is the AFBC primary output and the reference, nothing is scaled.
	 */
	bool				afbc_cap;
	unsigned int			afbc_chk_frames;
	void				*afbc_aux;''')

ed('cedrus.h', '''extern unsigned int cedrus_afbc_ref;
''', '''extern unsigned int cedrus_afbc_ref;
extern unsigned int cedrus_afbc_cap;
extern bool cedrus_afbc_check;
''')

ed('cedrus.h', '''static inline bool cedrus_afbc_active(struct cedrus_ctx *ctx)
{
	return ctx->afbc_recon && ctx->afbc_aux && cedrus_scaling(ctx);
}''', '''static inline bool cedrus_afbc_active(struct cedrus_ctx *ctx)
{
	if (!ctx->afbc_aux)
		return false;
	if (ctx->afbc_cap)
		return true;
	return ctx->afbc_recon && cedrus_scaling(ctx);
}''')

ed('cedrus.h', '''	if (!buf)
		return 0;

	if (cedrus_scaling(ctx)) {''', '''	if (!buf)
		return 0;

	/*
	 * AFBC capture: the luma slot is the buffer itself (the headers carry
	 * the body offsets); the chroma slot gets the shared aux buffer, as
	 * the vendor fills it in AFBC mode.
	 */
	if (ctx->afbc_cap)
		return plane ? ctx->afbc_aux_addr :
			       vb2_dma_contig_plane_dma_addr(buf, 0);

	if (cedrus_scaling(ctx)) {''')

# exports for the check path
ed('cedrus.h', '#endif\n', '''void cedrus_afbc_check_program(struct cedrus_ctx *ctx, struct vb2_buffer *dst);
int cedrus_afbc_sysfs_init(struct device *dev);
void cedrus_afbc_sysfs_exit(struct device *dev);

#endif
''', count=1) if open(d + 'cedrus.h').read().count('#endif\n') == 1 else None

# ---------------------------------------------------------------- cedrus.c
ed('cedrus.c', '''MODULE_PARM_DESC(afbc_ref,''', '''unsigned int cedrus_afbc_cap = 1;
module_param_named(afbc_cap, cedrus_afbc_cap, uint, 0644);
MODULE_PARM_DESC(afbc_cap, "Offer the AFBC capture format (SXA8) for 8-bit H.265 without scaling: 0 = no, 1 = yes (default); read at format negotiation");

bool cedrus_afbc_check;
module_param_named(afbc_check, cedrus_afbc_check, bool, 0644);
MODULE_PARM_DESC(afbc_check, "TEST: with the AFBC capture format also write each picture 1:1 as linear NV12 into a shadow and log an FNV-1a hash of its visible samples per frame (codecbench order); read when buffers are set up");

MODULE_PARM_DESC(afbc_ref,''')

src = open(d + 'cedrus.c').read()
# sysfs dump files on the platform device (best effort, last step of probe)
old_ret = """		goto err_m2m_mc;
	}

	return 0;
"""
assert src.count(old_ret) == 1
src = src.replace(old_ret, """		goto err_m2m_mc;
	}

	if (cedrus_afbc_sysfs_init(&pdev->dev))
		dev_warn(&pdev->dev, "no AFBC dump files\\n");

	return 0;
""")
src = src.replace('''	cedrus_hw_remove(dev);
}''', '''	cedrus_afbc_sysfs_exit(&pdev->dev);
	cedrus_hw_remove(dev);
}''', 1)
open(d + 'cedrus.c', 'w').write(src)

# ---------------------------------------------------------------- cedrus_video.c
ed('cedrus_video.c', '''	{
		.pixelformat	= V4L2_PIX_FMT_YVU420,
		.directions	= CEDRUS_DECODE_DST,
		.capabilities	= CEDRUS_CAPABILITY_UNTILED,
	},
};''', '''	{
		.pixelformat	= V4L2_PIX_FMT_YVU420,
		.directions	= CEDRUS_DECODE_DST,
		.capabilities	= CEDRUS_CAPABILITY_UNTILED,
	},
	{
		/* Last, so no client picks it by accident; see cedrus_afbc_cap_ok(). */
		.pixelformat	= V4L2_PIX_FMT_SUNXI_AFBC8,
		.directions	= CEDRUS_DECODE_DST,
		.capabilities	= CEDRUS_CAPABILITY_POLYPHASE |
				  CEDRUS_CAPABILITY_H265_DEC,
	},
};

/*
 * The AFBC capture format exists for 8-bit H.265 on the H713 only, and only
 * while the picture is neither cropped nor scaled: the capture buffer is the
 * engine's primary output and its reference at once.
 */
static bool cedrus_afbc_cap_ok(struct cedrus_ctx *ctx)
{
	return cedrus_afbc_cap &&
	       ctx->src_fmt.pixelformat == V4L2_PIX_FMT_HEVC_SLICE &&
	       ctx->bit_depth <= 8 &&
	       ctx->crop.width == ctx->src_fmt.width &&
	       ctx->crop.height == ctx->src_fmt.height;
}

static bool cedrus_format_usable(struct cedrus_ctx *ctx,
				 const struct cedrus_format *fmt)
{
	if (!cedrus_is_capable(ctx, fmt->capabilities))
		return false;
	if (fmt->pixelformat == V4L2_PIX_FMT_SUNXI_AFBC8)
		return cedrus_afbc_cap_ok(ctx);
	return true;
}''')

ed('cedrus_video.c', '''		fmt = &cedrus_formats[i];

		if (!cedrus_is_capable(ctx, fmt->capabilities) ||
		    !(fmt->directions & directions))''', '''		fmt = &cedrus_formats[i];

		if (!cedrus_format_usable(ctx, fmt) ||
		    !(fmt->directions & directions))''')

ed('cedrus_video.c', '''	for (i = 0; i < CEDRUS_FORMATS_COUNT; i++) {
		if (!cedrus_is_capable(ctx, cedrus_formats[i].capabilities))
			continue;''', '''	for (i = 0; i < CEDRUS_FORMATS_COUNT; i++) {
		if (!cedrus_format_usable(ctx, &cedrus_formats[i]))
			continue;''')

ed('cedrus_video.c', '''	case V4L2_PIX_FMT_NV12_32L32:
		/* 32-aligned stride. */''', '''	case V4L2_PIX_FMT_SUNXI_AFBC8:
		/* One plane of headers and bodies; see hy450-afbc.h. */
		bytesperline = 0;
		sizeimage = cedrus_afbc_size(width, height);
		break;

	case V4L2_PIX_FMT_NV12_32L32:
		/* 32-aligned stride. */''')

# selection is refused for the AFBC capture format
ed('cedrus_video.c', '''	vq = v4l2_m2m_get_vq(ctx->fh.m2m_ctx, V4L2_BUF_TYPE_VIDEO_CAPTURE);
	if (vb2_is_busy(vq))
		return -EBUSY;

	if (sel->target == V4L2_SEL_TGT_CROP)''', '''	vq = v4l2_m2m_get_vq(ctx->fh.m2m_ctx, V4L2_BUF_TYPE_VIDEO_CAPTURE);
	if (vb2_is_busy(vq))
		return -EBUSY;

	/* The AFBC capture buffer is the unscaled reconstruction. */
	if (ctx->dst_fmt.pixelformat == V4L2_PIX_FMT_SUNXI_AFBC8)
		return -EINVAL;

	if (sel->target == V4L2_SEL_TGT_CROP)''')

ed('cedrus_video.c', '''void cedrus_update_recon_format(struct cedrus_ctx *ctx)
{
	ctx->recon_fmt = ctx->dst_fmt;''', '''void cedrus_update_recon_format(struct cedrus_ctx *ctx)
{
	ctx->afbc_cap = ctx->dst_fmt.pixelformat == V4L2_PIX_FMT_SUNXI_AFBC8;
	ctx->recon_fmt = ctx->dst_fmt;''')

# shadow buffers for the check
ed('cedrus_video.c', '''	if (V4L2_TYPE_IS_OUTPUT(vq->type) || !cedrus_scaling(ctx))
		return 0;

	cbuf->recon_size''', '''	if (V4L2_TYPE_IS_CAPTURE(vq->type) && ctx->afbc_cap) {
		if (!cedrus_afbc_check)
			return 0;
		cbuf->afbc_chk_size = PAGE_ALIGN(ALIGN(ctx->src_fmt.width, 32) *
						 ALIGN(ctx->src_fmt.height, 16) * 3 / 2);
		cbuf->afbc_chk = dma_alloc_attrs(dev->dev, cbuf->afbc_chk_size,
						 &cbuf->afbc_chk_dma, GFP_KERNEL, 0);
		if (!cbuf->afbc_chk)
			cbuf->afbc_chk_size = 0;	/* no check for this buffer */
		return 0;
	}

	if (V4L2_TYPE_IS_OUTPUT(vq->type) || !cedrus_scaling(ctx))
		return 0;

	cbuf->recon_size''')

ed('cedrus_video.c', '''	struct cedrus_buffer *cbuf = vb2_to_cedrus_buffer(vb);

	if (!cbuf->recon)
		return;
''', '''	struct cedrus_buffer *cbuf = vb2_to_cedrus_buffer(vb);

	if (cbuf->afbc_chk) {
		dma_free_attrs(ctx->dev->dev, cbuf->afbc_chk_size,
			       cbuf->afbc_chk, cbuf->afbc_chk_dma, 0);
		cbuf->afbc_chk = NULL;
		cbuf->afbc_chk_size = 0;
	}

	if (!cbuf->recon)
		return;
''')

ed('cedrus_video.c', '''	if (V4L2_TYPE_IS_CAPTURE(vq->type))
		cedrus_guard_check(vb, ctx->dst_fmt.sizeimage);
''', '''	if (V4L2_TYPE_IS_CAPTURE(vq->type))
		cedrus_guard_check(vb, ctx->dst_fmt.sizeimage);

	if (V4L2_TYPE_IS_CAPTURE(vq->type) && ctx->afbc_cap)
		cedrus_afbc_check_finish(ctx, vb);
''')

# the check / dump helpers, placed before cedrus_buf_finish
ed('cedrus_video.c', '''static void cedrus_buf_finish(struct vb2_buffer *vb)''', r'''/*
 * AFBC capture check and dump.
 *
 * The hash is codecbench's (FNV-1a 64 over the visible luma, then the U and
 * then the V samples), so the per-frame values can be compared with the
 * linear path's FRAME lines; they come in decode order here, so compare them
 * as sets. afbc_check_h overrides the visible height (0 = the coded height).
 *
 * afbc_dump=N copies the N-th checked frame of a stream (0 = first) into
 * memory: /sys/.../afbc_dump_afbc (the capture buffer, sizeimage bytes) and
 * afbc_dump_nv12 (the shadow, visible w x h luma then w x h/2 chroma).
 */
static unsigned int afbc_check_h;
module_param(afbc_check_h, uint, 0644);
MODULE_PARM_DESC(afbc_check_h, "TEST: visible height for the AFBC check hash (0 = coded height)");

static int afbc_dump = -1;
module_param(afbc_dump, int, 0644);
MODULE_PARM_DESC(afbc_dump, "TEST: with afbc_check, copy the N-th checked frame (AFBC + linear) for the afbc_dump_* sysfs files; -1 = off");

static DEFINE_MUTEX(cedrus_afbc_dump_lock);
static u8 *cedrus_afbc_dump_afbc;
static size_t cedrus_afbc_dump_afbc_len;
static u8 *cedrus_afbc_dump_nv12;
static size_t cedrus_afbc_dump_nv12_len;

static u64 cedrus_fnv(u64 h, const u8 *p, unsigned int n, unsigned int step)
{
	unsigned int i;

	for (i = 0; i < n; i++) {
		h ^= p[(size_t)i * step];
		h *= 1099511628211ULL;
	}
	return h;
}

static void cedrus_afbc_dump(struct cedrus_ctx *ctx, struct vb2_buffer *vb,
			     const u8 *nv12, unsigned int stride,
			     unsigned int w, unsigned int h)
{
	size_t afbc_len = ctx->dst_fmt.sizeimage;
	struct dma_buf *dbuf = vb->planes[0].dbuf;
	u8 *a, *n;
	void *va;
	unsigned int y;

	a = vmalloc(afbc_len);
	n = vmalloc((size_t)w * h * 3 / 2);
	if (!a || !n)
		goto out;

	if (dbuf)
		dma_buf_begin_cpu_access(dbuf, DMA_FROM_DEVICE);
	va = vb2_plane_vaddr(vb, 0);
	if (va)
		memcpy(a, va, afbc_len);
	if (dbuf)
		dma_buf_end_cpu_access(dbuf, DMA_FROM_DEVICE);
	if (!va) {
		dev_warn(ctx->dev->dev, "afbc-check: no kernel mapping of the capture buffer, nothing dumped\n");
		goto out;
	}
	for (y = 0; y < h; y++)
		memcpy(n + (size_t)y * w, nv12 + (size_t)y * stride, w);
	for (y = 0; y < h / 2; y++)
		memcpy(n + (size_t)w * h + (size_t)y * w,
		       nv12 + (size_t)stride * ALIGN(ctx->src_fmt.height, 16) +
		       (size_t)y * stride, w);

	mutex_lock(&cedrus_afbc_dump_lock);
	swap(cedrus_afbc_dump_afbc, a);
	cedrus_afbc_dump_afbc_len = afbc_len;
	swap(cedrus_afbc_dump_nv12, n);
	cedrus_afbc_dump_nv12_len = (size_t)w * h * 3 / 2;
	mutex_unlock(&cedrus_afbc_dump_lock);
	dev_info(ctx->dev->dev, "afbc-check: dumped frame %u: afbc %zu bytes (%ux%u coded), nv12 %ux%u\n",
		 ctx->afbc_chk_frames, afbc_len, ctx->src_fmt.width,
		 ctx->src_fmt.height, w, h);
out:
	vfree(a);
	vfree(n);
}

static void cedrus_afbc_check_finish(struct cedrus_ctx *ctx,
				     struct vb2_buffer *vb)
{
	struct cedrus_buffer *cbuf = vb2_to_cedrus_buffer(vb);
	unsigned int w = ctx->src_fmt.width;
	unsigned int h = afbc_check_h ? afbc_check_h : ctx->src_fmt.height;
	unsigned int stride = ALIGN(w, 32);
	const u8 *y, *c;
	u64 hash = 1469598103934665603ULL;
	unsigned int r;

	if (!cbuf->afbc_chk || !cbuf->afbc_chk_pending)
		return;
	cbuf->afbc_chk_pending = false;
	if (vb->state != VB2_BUF_STATE_DONE)
		return;

	y = cbuf->afbc_chk;
	c = y + (size_t)stride * ALIGN(ctx->src_fmt.height, 16);
	for (r = 0; r < h; r++)
		hash = cedrus_fnv(hash, y + (size_t)r * stride, w, 1);
	for (r = 0; r < h / 2; r++)
		hash = cedrus_fnv(hash, c + (size_t)r * stride, w / 2, 2);
	for (r = 0; r < h / 2; r++)
		hash = cedrus_fnv(hash, c + (size_t)r * stride + 1, w / 2, 2);

	dev_info(ctx->dev->dev, "afbc-check: frame %u ts %llu hash %016llx\n",
		 ctx->afbc_chk_frames, vb->timestamp, hash);

	if (afbc_dump >= 0 && ctx->afbc_chk_frames == (unsigned int)afbc_dump)
		cedrus_afbc_dump(ctx, vb, y, stride, w, h);
	ctx->afbc_chk_frames++;
}

static ssize_t cedrus_afbc_dump_read(u8 *buf, size_t len, char *out,
				     loff_t off, size_t count)
{
	ssize_t ret;

	mutex_lock(&cedrus_afbc_dump_lock);
	if (!buf || off >= len) {
		ret = 0;
	} else {
		ret = min_t(size_t, count, len - off);
		memcpy(out, buf + off, ret);
	}
	mutex_unlock(&cedrus_afbc_dump_lock);
	return ret;
}

static ssize_t afbc_dump_afbc_read(struct file *f, struct kobject *kobj,
				   const struct bin_attribute *a, char *out,
				   loff_t off, size_t count)
{
	return cedrus_afbc_dump_read(cedrus_afbc_dump_afbc,
				     cedrus_afbc_dump_afbc_len, out, off, count);
}

static ssize_t afbc_dump_nv12_read(struct file *f, struct kobject *kobj,
				   const struct bin_attribute *a, char *out,
				   loff_t off, size_t count)
{
	return cedrus_afbc_dump_read(cedrus_afbc_dump_nv12,
				     cedrus_afbc_dump_nv12_len, out, off, count);
}

MODULE_IMPORT_NS("DMA_BUF");

static const BIN_ATTR_RO(afbc_dump_afbc, 0);
static const BIN_ATTR_RO(afbc_dump_nv12, 0);

int cedrus_afbc_sysfs_init(struct device *dev)
{
	int ret = device_create_bin_file(dev, &bin_attr_afbc_dump_afbc);

	if (!ret)
		ret = device_create_bin_file(dev, &bin_attr_afbc_dump_nv12);
	return ret;
}

void cedrus_afbc_sysfs_exit(struct device *dev)
{
	device_remove_bin_file(dev, &bin_attr_afbc_dump_afbc);
	device_remove_bin_file(dev, &bin_attr_afbc_dump_nv12);
	mutex_lock(&cedrus_afbc_dump_lock);
	vfree(cedrus_afbc_dump_afbc);
	vfree(cedrus_afbc_dump_nv12);
	cedrus_afbc_dump_afbc = NULL;
	cedrus_afbc_dump_nv12 = NULL;
	mutex_unlock(&cedrus_afbc_dump_lock);
}

static void cedrus_buf_finish(struct vb2_buffer *vb)''')

# aux buffer: for every H.265 stream on the H713 (AFBC capture needs it as well as the scaled AFBC path)
ed('cedrus_video.c', '''		if (ctx->afbc_recon && cedrus_can_scale(ctx)) {''',
   '''		if (ctx->src_fmt.pixelformat == V4L2_PIX_FMT_HEVC_SLICE &&
		    cedrus_can_scale(ctx)) {''')
ed('cedrus_video.c', '''			if (!ctx->afbc_aux)
				ctx->afbc_aux_size = 0;	/* falls back to tiled */
		}''', '''			if (!ctx->afbc_aux) {
				ctx->afbc_aux_size = 0;
				/* the scaled path falls back to tiled; AFBC capture cannot */
				if (ctx->afbc_cap) {
					ret = -ENOMEM;
					goto err_scaler;
				}
			}
		}
		ctx->afbc_chk_frames = 0;''')

# includes
src = open(d + 'cedrus_video.c').read()
if '#include <linux/dma-buf.h>' not in src:
    src = src.replace('#include <linux/pm_runtime.h>', '#include <linux/dma-buf.h>\n#include <linux/pm_runtime.h>\n#include <linux/vmalloc.h>', 1)
open(d + 'cedrus_video.c', 'w').write(src)

# ---------------------------------------------------------------- cedrus_dec.c
ed('cedrus_dec.c', '''	cedrus_dst_format_set(dev, cedrus_scaling(ctx) ? &ctx->recon_fmt
						       : &ctx->dst_fmt);
''', '''	if (!ctx->afbc_cap)
		cedrus_dst_format_set(dev, cedrus_scaling(ctx) ? &ctx->recon_fmt
							       : &ctx->dst_fmt);
''')
ed('cedrus_dec.c', '''	if (!error)
		cedrus_sd_program(ctx, &run.dst->vb2_buf);''', '''	if (!error && ctx->afbc_cap)
		cedrus_afbc_check_program(ctx, &run.dst->vb2_buf);
	else if (!error)
		cedrus_sd_program(ctx, &run.dst->vb2_buf);''')

# ---------------------------------------------------------------- cedrus_hw.c: split sd_program, add the check program
src = open(d + 'cedrus_hw.c').read()
a = src.index('void cedrus_sd_program(struct cedrus_ctx *ctx, struct vb2_buffer *dst)')
b = src.index('\n}\n', a) + 3
body = src[a:b]
new = body
new = new.replace('''void cedrus_sd_program(struct cedrus_ctx *ctx, struct vb2_buffer *dst)
{
	struct cedrus_dev *dev = ctx->dev;
	dma_addr_t luma = cedrus_buf_addr(dst, &ctx->dst_fmt, 0);
	dma_addr_t chroma = cedrus_buf_addr(dst, &ctx->dst_fmt, 1);
	unsigned int stride = ctx->dst_fmt.bytesperline;
	u32 reg;

	if (!cedrus_scaling(ctx))
		return;
''', '''static void cedrus_sd_program_to(struct cedrus_ctx *ctx, dma_addr_t luma,
				 dma_addr_t chroma, unsigned int stride,
				 unsigned int out_h, unsigned int top1_out_w,
				 unsigned int top1_out_h)
{
	struct cedrus_dev *dev = ctx->dev;
	u32 reg;
''')
assert new != body
new = new.replace('VE_CHROMA_BUF_LEN_SDRT(stride * ctx->dst_fmt.height / 4)', 'VE_CHROMA_BUF_LEN_SDRT(stride * out_h / 4)')
new = new.replace('''			      ctx->compose.width, ctx->compose.height);''', '''			      top1_out_w, top1_out_h);''')
assert 'top1_out_w, top1_out_h);' in new and 'out_h / 4' in new
new += '''
void cedrus_sd_program(struct cedrus_ctx *ctx, struct vb2_buffer *dst)
{
	if (!cedrus_scaling(ctx))
		return;

	cedrus_sd_program_to(ctx, cedrus_buf_addr(dst, &ctx->dst_fmt, 0),
			     cedrus_buf_addr(dst, &ctx->dst_fmt, 1),
			     ctx->dst_fmt.bytesperline, ctx->dst_fmt.height,
			     ctx->compose.width, ctx->compose.height);
}

/*
 * AFBC capture: program the primary output as the vendor does for AFBC
 * (format code 5, chroma length and strides 0) and, in check mode, a 1:1
 * linear NV12 secondary output into the buffer's shadow -- the same engine
 * configuration as the scaled AFBC path, with the AFBC picture in the
 * capture buffer instead of a private reconstruction.
 */
void cedrus_afbc_check_program(struct cedrus_ctx *ctx, struct vb2_buffer *dst)
{
	struct cedrus_buffer *cbuf = vb2_to_cedrus_buffer(dst);
	unsigned int stride = ALIGN(ctx->src_fmt.width, 32);
	unsigned int h = ALIGN(ctx->src_fmt.height, 16);

	cbuf->afbc_chk_pending = false;
	if (!cbuf->afbc_chk)
		return;

	cedrus_sd_program_to(ctx, cbuf->afbc_chk_dma,
			     cbuf->afbc_chk_dma + (dma_addr_t)stride * h,
			     stride, h, ctx->crop.width, ctx->crop.height);
	cbuf->afbc_chk_pending = true;
}
'''
src = src[:a] + new + src[b:]
open(d + 'cedrus_hw.c', 'w').write(src)

ed('cedrus_dec.c', '''	if (cedrus_afbc_active(ctx)) {
		cedrus_write(dev, VE_PRIMARY_OUT_FMT, VE_PRIMARY_OUT_FMT_AFBC);''', '''	if (cedrus_afbc_active(ctx)) {
		/* the same for the AFBC capture format, without the secondary */
		cedrus_write(dev, VE_PRIMARY_OUT_FMT, VE_PRIMARY_OUT_FMT_AFBC);''')
print("ok")
