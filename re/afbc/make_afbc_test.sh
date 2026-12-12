#!/bin/bash
# AFBC reconstruction test module (2026-12-12, DRAFT, not run on the device).
# Copies cedrus-0923 (current source with 0922+0923) to a NEW directory cedrus-afbc and adds two load/run-time
# test switches:
#   force_sd=1   decode 8-bit H.264/H.265 through the private reconstruction + secondary output even at 1:1
#                (the switch of the cedrus-tiled test, 235 -> 212 fps with a tiled reconstruction)
#   afbc_ref=1   H.265 8-bit only: the private reconstruction (what the engine writes as primary output and
#                predicts from) is AFBC instead of 32x32 tiled NV12; the capture buffer still gets linear NV12
#                from the secondary output. Latched per stream when the capture format is set.
#   afbc_ref=2   same, and the reconstruction gets a kernel mapping so the first AFBC header words of each
#                finished frame are logged (ratelimited) -- proves the engine wrote AFBC headers.
# Register values are the vendor's (libVE FUN_0001680c, libawh265 HevcSetNewRef/HevcSetOutputConfigReg/
# HevcDecodeOneSlice, libfbm FbmCreateBuffer), see re/afbc/REPORT.md. Nothing is deleted.
set -euo pipefail
W=~/build/h713/vefreq-test
cd $W
[ -e cedrus-afbc ] && { echo "cedrus-afbc exists already"; exit 1; }
rsync -a --exclude='*.o' --exclude='*.ko' --exclude='.*.cmd' --exclude='*.mod' --exclude='*.mod.c' \
	--exclude=modules.order --exclude=Module.symvers --exclude='*.orig' cedrus-0923/ cedrus-afbc/
python3 - <<"EOF"
import os
D=os.path.expanduser("~/build/h713/vefreq-test/cedrus-afbc/")
def sub(f, old, new, cnt=1):
    p=D+f; s=open(p).read()
    assert s.count(old)==cnt, (f, old[:60], s.count(old))
    open(p,"w").write(s.replace(old,new))

# --- registers -------------------------------------------------------------------------------------------
sub("cedrus_regs.h", "#define VE_MODE_DEC_MPEG			(0x00 << 0)\n",
"""#define VE_MODE_DEC_MPEG			(0x00 << 0)
/*
 * AFBC write/read for the H.264/H.265 engine on VE 0x33110/0x12011 (H713).
 * The vendor libVE (FUN_0001680c, VeEnableVe/VeReset) sets these three and
 * clears bits 26/27 whenever VeSetEnableAfbcFlag(1) was called; names are
 * ours, the meaning of each single bit is not known.
 */
#define VE_MODE_AFBC_BIT4			BIT(4)
#define VE_MODE_AFBC_BIT12			BIT(12)
#define VE_MODE_AFBC_EN				BIT(29)
#define VE_MODE_AFBC_MASK			(VE_MODE_AFBC_BIT4 | VE_MODE_AFBC_BIT12 | \\
						 VE_MODE_AFBC_EN)
""")
sub("cedrus_regs.h", "#define VE_PRIMARY_OUT_FMT_NV21			(0x05 << 4)\n",
"""#define VE_PRIMARY_OUT_FMT_NV21			(0x05 << 4)
/* libawh265: pixel format 0x1c (AFBC) maps to primary format code 5, the NV21 code. */
#define VE_PRIMARY_OUT_FMT_AFBC			(0x05 << 4)
""")

# --- context / buffer fields, switches, helpers --------------------------------------------------------
sub("cedrus.h", "\tdma_addr_t			recon_dma;\n\tsize_t				recon_size;\n",
"\tdma_addr_t			recon_dma;\n\tsize_t				recon_size;\n\tunsigned long			recon_attrs;\n")
sub("cedrus.h", "\tvoid				*scaler_buf;\n\tdma_addr_t			scaler_buf_addr;\n",
"""\tvoid				*scaler_buf;
	dma_addr_t			scaler_buf_addr;
	/*
	 * TEST (afbc_ref): the reconstruction is AFBC. Latched with the
	 * reconstruction format; afbc_aux is the shared buffer the vendor puts
	 * into every frame-info chroma slot in AFBC + polyphase-scaler mode.
	 */
	bool				afbc_recon;
	void				*afbc_aux;
	dma_addr_t			afbc_aux_addr;
	size_t				afbc_aux_size;
""")
sub("cedrus.h", """static inline bool cedrus_scaling(struct cedrus_ctx *ctx)
{
	return""", """extern bool cedrus_force_sd;
extern unsigned int cedrus_afbc_ref;

static inline bool cedrus_scaling(struct cedrus_ctx *ctx)
{
	if (cedrus_force_sd && ctx->bit_depth <= 8 &&
	    (ctx->src_fmt.pixelformat == V4L2_PIX_FMT_H264_SLICE ||
	     ctx->src_fmt.pixelformat == V4L2_PIX_FMT_HEVC_SLICE))
		return true;

	return""")
sub("cedrus.h", """static inline dma_addr_t cedrus_frame_addr(""",
"""/*
 * Vendor FBM size of one 8-bit AFBC frame (libfbm FbmCreateBuffer): 16x16
 * superblocks over (height + 4) rows -- the engine writes the picture four
 * rows down (header top_crop = 4) -- at 16 header + 384 body bytes each, plus
 * 0x420. The engine needs no other address: header entries carry the body
 * offsets, so luma slot = buffer, chroma slot unused.
 */
static inline size_t cedrus_afbc_size(unsigned int w, unsigned int h)
{
	return (size_t)DIV_ROUND_UP(w, 16) * DIV_ROUND_UP(h + 4, 16) * 400 + 0x420;
}

static inline bool cedrus_afbc_active(struct cedrus_ctx *ctx)
{
	return ctx->afbc_recon && ctx->afbc_aux && cedrus_scaling(ctx);
}

static inline dma_addr_t cedrus_frame_addr(""")
sub("cedrus.h", """		if (WARN_ON_ONCE(!cbuf->recon))
			return 0;
""", """		if (WARN_ON_ONCE(!cbuf->recon))
			return 0;
		if (cedrus_afbc_active(ctx))
			return plane ? ctx->afbc_aux_addr : cbuf->recon_dma;
""")
sub("cedrus.c", "static const struct cedrus_variant sun4i_a10_cedrus_variant = {",
"""bool cedrus_force_sd;
module_param_named(force_sd, cedrus_force_sd, bool, 0644);
MODULE_PARM_DESC(force_sd, "TEST: always decode 8-bit H.264/H.265 through the private reconstruction + secondary output (1:1 when not scaling)");

unsigned int cedrus_afbc_ref;
module_param_named(afbc_ref, cedrus_afbc_ref, uint, 0644);
MODULE_PARM_DESC(afbc_ref, "TEST: 1 = 8-bit H.265 reconstruction in AFBC (needs the scaled path or force_sd), 2 = also log AFBC header words");

static const struct cedrus_variant sun4i_a10_cedrus_variant = {""")

# --- reconstruction format: AFBC size, latched switch ----------------------------------------------------
sub("cedrus_video.c", """	if (ctx->current_codec && ctx->current_codec->extra_cap_size)
		ctx->recon_fmt.sizeimage +=
			ctx->current_codec->extra_cap_size(ctx, &ctx->recon_fmt);
}""", """	if (ctx->current_codec && ctx->current_codec->extra_cap_size)
		ctx->recon_fmt.sizeimage +=
			ctx->current_codec->extra_cap_size(ctx, &ctx->recon_fmt);

	ctx->afbc_recon = cedrus_afbc_ref && ctx->bit_depth <= 8 &&
			  ctx->src_fmt.pixelformat == V4L2_PIX_FMT_HEVC_SLICE;
	if (ctx->afbc_recon)
		ctx->recon_fmt.sizeimage =
			max_t(u32, ctx->recon_fmt.sizeimage,
			      PAGE_ALIGN(cedrus_afbc_size(ctx->recon_fmt.width,
							  ctx->recon_fmt.height)));
}""")
sub("cedrus_video.c", """	cbuf->recon_size = ctx->recon_fmt.sizeimage;
	cbuf->recon = dma_alloc_attrs(dev->dev, cbuf->recon_size,
				      &cbuf->recon_dma, GFP_KERNEL,
				      DMA_ATTR_NO_KERNEL_MAPPING);""", """	cbuf->recon_size = ctx->recon_fmt.sizeimage;
	cbuf->recon_attrs = (ctx->afbc_recon && cedrus_afbc_ref >= 2) ?
			    0 : DMA_ATTR_NO_KERNEL_MAPPING;
	cbuf->recon = dma_alloc_attrs(dev->dev, cbuf->recon_size,
				      &cbuf->recon_dma, GFP_KERNEL,
				      cbuf->recon_attrs);""")
sub("cedrus_video.c", """	dma_free_attrs(ctx->dev->dev, cbuf->recon_size, cbuf->recon,
		       cbuf->recon_dma, DMA_ATTR_NO_KERNEL_MAPPING);""",
"""	dma_free_attrs(ctx->dev->dev, cbuf->recon_size, cbuf->recon,
		       cbuf->recon_dma, cbuf->recon_attrs);""")
# header words of a finished frame (afbc_ref=2): word 0 of a header entry is the body offset
sub("cedrus_video.c", """	if (V4L2_TYPE_IS_CAPTURE(vq->type))
		cedrus_guard_check(vb, ctx->dst_fmt.sizeimage);
}""", """	if (V4L2_TYPE_IS_CAPTURE(vq->type))
		cedrus_guard_check(vb, ctx->dst_fmt.sizeimage);

	if (V4L2_TYPE_IS_CAPTURE(vq->type) && cedrus_afbc_active(ctx)) {
		struct cedrus_buffer *cbuf = vb2_to_cedrus_buffer(vb);

		if (!cbuf->recon_attrs && cbuf->recon)
			dev_info_ratelimited(ctx->dev->dev,
					     "afbc: recon %pad header[0..1] %*ph\\n",
					     &cbuf->recon_dma, 32, cbuf->recon);
	}
}""")
# shared chroma-slot buffer, sized for the coded frame (the scaled output is never larger)
sub("cedrus_video.c", """		if (ctx->current_codec->start) {
			ret = ctx->current_codec->start(ctx);
			if (ret)
				goto err_scaler;
		}""", """		if (ctx->afbc_recon && cedrus_can_scale(ctx)) {
			ctx->afbc_aux_size = PAGE_ALIGN(ctx->src_fmt.width *
							ctx->src_fmt.height / 4);
			ctx->afbc_aux = dma_alloc_attrs(dev->dev,
							ctx->afbc_aux_size,
							&ctx->afbc_aux_addr,
							GFP_KERNEL,
							DMA_ATTR_NO_KERNEL_MAPPING);
			if (!ctx->afbc_aux)
				ctx->afbc_aux_size = 0;	/* falls back to tiled */
		}

		if (ctx->current_codec->start) {
			ret = ctx->current_codec->start(ctx);
			if (ret)
				goto err_scaler;
		}""")
sub("cedrus_video.c", """err_scaler:
	if (ctx->scaler_buf) {""", """err_scaler:
	if (ctx->afbc_aux) {
		dma_free_attrs(dev->dev, ctx->afbc_aux_size, ctx->afbc_aux,
			       ctx->afbc_aux_addr, DMA_ATTR_NO_KERNEL_MAPPING);
		ctx->afbc_aux = NULL;
	}
	if (ctx->scaler_buf) {""")
sub("cedrus_video.c", """		if (ctx->current_codec->stop)
			ctx->current_codec->stop(ctx);
""", """		if (ctx->current_codec->stop)
			ctx->current_codec->stop(ctx);

		if (ctx->afbc_aux) {
			dma_free_attrs(dev->dev, ctx->afbc_aux_size,
				       ctx->afbc_aux, ctx->afbc_aux_addr,
				       DMA_ATTR_NO_KERNEL_MAPPING);
			ctx->afbc_aux = NULL;
		}
""")

# --- top-level registers -----------------------------------------------------------------------------------
sub("cedrus_hw.c", """	cedrus_write(ctx->dev, VE_MODE, reg);

	return 0;
}""", """	if (ctx->src_fmt.pixelformat == V4L2_PIX_FMT_HEVC_SLICE &&
	    cedrus_afbc_active(ctx))
		reg |= VE_MODE_AFBC_MASK;

	cedrus_write(ctx->dev, VE_MODE, reg);

	return 0;
}""")
sub("cedrus_dec.c", '#include "cedrus_hw.h"\n', '#include "cedrus_hw.h"\n#include "cedrus_regs.h"\n')
sub("cedrus_dec.c", """	cedrus_dst_format_set(dev, cedrus_scaling(ctx) ? &ctx->recon_fmt
						       : &ctx->dst_fmt);
""", """	cedrus_dst_format_set(dev, cedrus_scaling(ctx) ? &ctx->recon_fmt
						       : &ctx->dst_fmt);

	/*
	 * TEST afbc_ref: AFBC primary output as the vendor programs it
	 * (HevcSetOutputConfigReg with pixel format 0x1c): primary format code
	 * 5, and FbmGetBufferSize returns nothing for AFBC, so chroma length
	 * and line strides stay 0. cedrus_sd_program() then adds the linear
	 * secondary output exactly as for the tiled reconstruction.
	 */
	if (cedrus_afbc_active(ctx)) {
		cedrus_write(dev, VE_PRIMARY_OUT_FMT, VE_PRIMARY_OUT_FMT_AFBC);
		cedrus_write(dev, VE_PRIMARY_CHROMA_BUF_LEN, 0);
		cedrus_write(dev, VE_PRIMARY_FB_LINE_STRIDE, 0);
		cedrus_write(dev, VE_CHROMA_BUF_LEN, 0);
	}
""")
print("edits applied")
EOF
podman exec h713-build bash -c "make -C /work/mainline/build/linux-6.18.38-ecfeb92b755aa6ae8122a77d184b4a719427a015533ed6700b4951a6445919b1 ARCH=arm64 LLVM=1 M=/work/vefreq-test/cedrus-afbc modules 2>&1 | grep -E 'error|warning:|LD .*ko'"
ls -la cedrus-afbc/sunxi-cedrus.ko && sha256sum cedrus-afbc/sunxi-cedrus.ko
(cd $W && diff -ru --exclude='*.o' --exclude='*.ko' --exclude='.*' --exclude='*.mod*' --exclude=modules.order \
	--exclude=Module.symvers --exclude='*.orig' cedrus-0923 cedrus-afbc > cedrus-afbc.diff || true)
cp cedrus-afbc.diff <project>/re/afbc/cedrus-afbc-test.diff
