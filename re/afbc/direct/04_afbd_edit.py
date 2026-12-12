#!/usr/bin/env python3
# AFBC frames on the AFBD video plane (kernel patch 0941): DRM_FORMAT_YUV420_8BIT with the Arm AFBC
# 16x16|SPARSE|SPLIT modifier on video-0, the video engine's frames (picture 4 rows down) scanned out
# compressed: VideoInfo color_format 2 + compress 1, VIDEO_CTRL 0x83000103, C0 = 0, no stride/crop.
# Run in WSL: python3 04_afbd_edit.py <dir with sun50i-h713-afbd.c>
import sys
d = sys.argv[1].rstrip('/') + '/'
P = d + 'sun50i-h713-afbd.c'
src = open(P).read()

def ed(old, new, count=1):
    global src
    n = src.count(old)
    assert n == count, (n, old[:90])
    src = src.replace(old, new)

ed('''#define H713_VIDEO_CTRL_ACTIVE	0x03000013''', '''#define H713_VIDEO_CTRL_ACTIVE	0x03000013
/*
 * Source 0 reading an Arm AFBC frame of the video engine (stock decd.ko
 * dec_reg_video_channel_attr_config, compressed case): bit 31 = compressed,
 * format byte 1, bit 4 (linear) clear; no strides, no crops. The display
 * firmware does the same from the VideoInfo record (compress word 23 = 1,
 * color_format word 16 = 2; NRWinNode_AfbdConfigure).
 */
#define H713_VIDEO_CTRL_AFBC	0x83000103
#define H713_AFBC_MODIFIER	DRM_FORMAT_MOD_ARM_AFBC(AFBC_FORMAT_MOD_BLOCK_SIZE_16x16 | \\
						AFBC_FORMAT_MOD_SPARSE | \\
						AFBC_FORMAT_MOD_SPLIT)''')

# record: color format + compress for AFBC
ed('''static void h713_afbd_build_video_info(u32 *rec, unsigned int w,
				       unsigned int h, unsigned int stride,''', '''/*
 * AFBC frames of the video engine carry the picture HY450 afbc_crop_top rows
 * down (the engine's header top_crop is 4); what the record says about that
 * is the open question of this plane, so it is a knob:
 *   afbc_rec = 0: picture size in the record, window (0, crop_top, w, h)
 *   afbc_rec = 1: frame size (h + crop_top) in the record, window the frame
 *   afbc_rec = 2: frame size in the record, window (0, crop_top, w, h)
 * Read at every enable of an AFBC frame.
 */
static unsigned int afbc_crop_top = 4;
module_param(afbc_crop_top, uint, 0644);
MODULE_PARM_DESC(afbc_crop_top, "Rows above the picture in an AFBC video frame (video engine: 4)");
static unsigned int afbc_rec;
module_param(afbc_rec, uint, 0644);
MODULE_PARM_DESC(afbc_rec, "TEST: how the VideoInfo record describes an AFBC frame's top rows (0..2, see source)");

static void h713_afbd_build_video_info(u32 *rec, unsigned int w,
				       unsigned int h, unsigned int stride,''')

ed('''				       const struct h713_window *dst_win,
				       enum h713_aspect aspect)
{
	memset(rec, 0, H713_VIDEO_INFO_WORDS * sizeof(*rec));''', '''				       const struct h713_window *dst_win,
				       enum h713_aspect aspect, bool afbc)
{
	unsigned int top = afbc ? afbc_crop_top : 0;

	memset(rec, 0, H713_VIDEO_INFO_WORDS * sizeof(*rec));''')

ed('''	rec[17] = 1;			/* BT.709 */
	rec[22] = stride;''', '''	rec[17] = 1;			/* BT.709 */
	rec[22] = stride;
	if (afbc) {
		/* stock HWC: setCompressEnable(1), setPictureInfo(.., compressed) */
		rec[16] = 2;
		rec[23] = 1;
		switch (afbc_rec) {
		case 1:
			rec[3] = rec[5] = rec[7] = h + top;
			break;
		case 2:
			rec[3] = rec[5] = h + top;
			rec[6] = top;
			break;
		default:
			rec[6] = top;
			break;
		}
	}''')

ed('''static bool h713_afbd_publish_video_info(struct h713_afbd *h, unsigned int w,
					 unsigned int hgt, unsigned int stride,
					 bool ring,
					 const struct h713_window *src_win,
					 const struct h713_window *dst_win,
					 enum h713_aspect aspect)''', '''static bool h713_afbd_publish_video_info(struct h713_afbd *h, unsigned int w,
					 unsigned int hgt, unsigned int stride,
					 bool ring,
					 const struct h713_window *src_win,
					 const struct h713_window *dst_win,
					 enum h713_aspect aspect, bool afbc)''')
ed('''				   ring ? src_win : NULL, ring ? dst_win : NULL,
				   aspect);''', '''				   ring ? src_win : NULL, ring ? dst_win : NULL,
				   aspect, afbc);''')

# atomic_check: AFBC branch before the linear checks
ed('''	mode = &crtc_state->mode;
	fb = new_state->fb;
	if (!new_state->visible ||
	    (fb->format->format != DRM_FORMAT_NV12 &&''', '''	mode = &crtc_state->mode;
	fb = new_state->fb;

	/*
	 * HY450: an AFBC frame of the video engine (YUV420 8-bit, 16x16,
	 * sparse, split), full screen and unscaled. The frame holds
	 * afbc_crop_top rows above the picture: the source rectangle is the
	 * picture, at y = 0 or at y = afbc_crop_top (an Android crop).
	 */
	if (new_state->visible && fb->modifier == H713_AFBC_MODIFIER) {
		if (ring || fb->format->format != DRM_FORMAT_YUV420_8BIT ||
		    fb->width != mode->hdisplay ||
		    fb->height < mode->vdisplay + afbc_crop_top ||
		    new_state->src_x || new_state->src_w != fb->width << 16 ||
		    new_state->src_h != mode->vdisplay << 16 ||
		    (new_state->src_y && new_state->src_y != afbc_crop_top << 16) ||
		    new_state->crtc_x || new_state->crtc_y ||
		    new_state->crtc_w != mode->hdisplay ||
		    new_state->crtc_h != mode->vdisplay ||
		    s->src_window || s->dst_window)
			return -EINVAL;
		y = drm_fb_dma_get_gem_addr(fb, new_state, 0);
		if (!y || upper_32_bits(y))
			return -ERANGE;
		return 0;
	}

	if (!new_state->visible ||
	    (fb->format->format != DRM_FORMAT_NV12 &&''')

# drm_fb_dma_get_gem_addr adds src_y * pitch: for AFBC compute the base directly
ed('''static void h713_afbd_video_atomic_update(struct drm_plane *plane,
					  struct drm_atomic_state *state)
{''', '''/* The frame's base: AFBC headers carry the body offsets, nothing is offset by the source rectangle. */
static u32 h713_afbd_afbc_base(struct drm_framebuffer *fb)
{
	struct drm_gem_dma_object *obj = drm_fb_dma_get_gem_obj(fb, 0);

	return lower_32_bits(obj->dma_addr + fb->offsets[0]);
}

static void h713_afbd_video_atomic_update(struct drm_plane *plane,
					  struct drm_atomic_state *state)
{''')

ed('''	bool ring, nv16;
	bool published = false;
	u32 y, c;
''', '''	bool ring, nv16, afbc;
	bool published = false;
	u32 y, c;
''')

ed('''	nv16 = fb->format->format == DRM_FORMAT_NV16;
	ring = s->hdmi_ring;
''', '''	nv16 = fb->format->format == DRM_FORMAT_NV16;
	ring = s->hdmi_ring;
	afbc = fb->modifier == H713_AFBC_MODIFIER;
''')

ed('''		if (old_state && old_state->fb &&
		    old_state->fb->format->format == fb->format->format &&''', '''		if (old_state && old_state->fb &&
		    old_state->fb->modifier == fb->modifier &&
		    old_state->fb->format->format == fb->format->format &&''')
ed('''			y = lower_32_bits(drm_fb_dma_get_gem_addr(fb, new_state, 0));
			c = lower_32_bits(drm_fb_dma_get_gem_addr(fb, new_state, 1));
			spin_lock_irqsave(&h->ring_lock, flags);
			h713_afbd_queue_pair(h, y, c);
			spin_unlock_irqrestore(&h->ring_lock, flags);
			return;''', '''			if (afbc) {
				y = h713_afbd_afbc_base(fb);
				c = 0;
			} else {
				y = lower_32_bits(drm_fb_dma_get_gem_addr(fb, new_state, 0));
				c = lower_32_bits(drm_fb_dma_get_gem_addr(fb, new_state, 1));
			}
			spin_lock_irqsave(&h->ring_lock, flags);
			h713_afbd_queue_pair(h, y, c);
			spin_unlock_irqrestore(&h->ring_lock, flags);
			return;''')

# a switch between linear and AFBC while the plane is up: take it down and enable it again
ed('''	/* The hardware mux is exclusive: quiesce RGB before source 0. */
	if (!h->video_active) {''', '''	/*
	 * Linear <-> AFBC while the plane is up: the record changes (a signal
	 * event for the firmware), so go through a full disable and enable.
	 * Streams switch at most once per stream start.
	 */
	if (h->video_active && !ring && afbc != h->video_afbc)
		h713_afbd_video_stop(h);

	/* The hardware mux is exclusive: quiesce RGB before source 0. */
	if (!h->video_active) {''')

ed('''		published = h713_afbd_publish_video_info(h, fb->width,
							 ring ? fb->height : hgt,
							 fb->pitches[0], ring,
							 h713_afbd_window(s->src_window),
							 h713_afbd_window(s->dst_window),
							 s->aspect);''', '''		published = h713_afbd_publish_video_info(h, fb->width,
							 ring ? fb->height : hgt,
							 afbc ? fb->width : fb->pitches[0],
							 ring,
							 h713_afbd_window(s->src_window),
							 h713_afbd_window(s->dst_window),
							 s->aspect, afbc);''')

ed('''	writel(h713_video_size_m1(w, hgt), h->regs + AFBD_VIDEO_SIZE_M1);
	writel(h713_video_block_m1(w, hgt), h->regs + AFBD_VIDEO_BLOCK_M1);
	writel(fb->pitches[0], h->regs + AFBD_VIDEO_Y_STRIDE);
''', '''	if (afbc) {
		/* decd: SIZE_M1 = (h - 1, w - 1), BLOCK_M1 = ((h - 1) >> 4, (w - 1) >> 4), the frame's rows */
		unsigned int fh = hgt + afbc_crop_top;

		writel(((fh - 1) << 16) | (w - 1), h->regs + AFBD_VIDEO_SIZE_M1);
		writel((((fh - 1) >> 4) << 16) | ((w - 1) >> 4),
		       h->regs + AFBD_VIDEO_BLOCK_M1);
		writel(0, h->regs + AFBD_VIDEO_Y_STRIDE);
		writel(0, h->regs + AFBD_VIDEO_C_STRIDE);
		writel(0, h->regs + AFBD_VIDEO_CROP_Y);
		writel(0, h->regs + AFBD_VIDEO_CROP_C);
		goto programmed;
	}

	writel(h713_video_size_m1(w, hgt), h->regs + AFBD_VIDEO_SIZE_M1);
	writel(h713_video_block_m1(w, hgt), h->regs + AFBD_VIDEO_BLOCK_M1);
	writel(fb->pitches[0], h->regs + AFBD_VIDEO_Y_STRIDE);
''')

ed('''	writel(((hgt / 2) << 16) | w, h->regs + AFBD_VIDEO_CROP_C);

	writel(1, h->regs + AFBD_VIDEO_GATE);''', '''	writel(((hgt / 2) << 16) | w, h->regs + AFBD_VIDEO_CROP_C);

programmed:
	writel(1, h->regs + AFBD_VIDEO_GATE);''')

ed('''	if (!ring || !h713_afbd_read_ring(h, &y, &c)) {
		/*
		 * The live display service consumes a complete four-entry
		 * queue. A repeated frame is the proven static representation
		 * of one KMS buffer.
		 */
		y = lower_32_bits(drm_fb_dma_get_gem_addr(fb, new_state, 0));
		c = lower_32_bits(drm_fb_dma_get_gem_addr(fb, new_state, 1));
		h->ring_y = 0;''', '''	if (afbc) {
		y = h713_afbd_afbc_base(fb);
		c = 0;
		h->ring_y = 0;
	} else if (!ring || !h713_afbd_read_ring(h, &y, &c)) {
		/*
		 * The live display service consumes a complete four-entry
		 * queue. A repeated frame is the proven static representation
		 * of one KMS buffer.
		 */
		y = lower_32_bits(drm_fb_dma_get_gem_addr(fb, new_state, 0));
		c = lower_32_bits(drm_fb_dma_get_gem_addr(fb, new_state, 1));
		h->ring_y = 0;''')

ed('''	writel(H713_VIDEO_CTRL_ACTIVE & ~H713_VIDEO_CTRL_FORMAT,
	       h->regs + AFBD_VIDEO_CTRL);
	writel(1, h->regs + AFBD_VIDEO_READY);
	h713_afbd_wait_ready(h, AFBD_VIDEO_READY, "video enable");''', '''	writel(afbc ? H713_VIDEO_CTRL_AFBC :
		      H713_VIDEO_CTRL_ACTIVE & ~H713_VIDEO_CTRL_FORMAT,
	       h->regs + AFBD_VIDEO_CTRL);
	writel(1, h->regs + AFBD_VIDEO_READY);
	h713_afbd_wait_ready(h, AFBD_VIDEO_READY, "video enable");
	h->video_afbc = afbc;''')

ed('''	bool video_active;''', '''	bool video_active;
	bool video_afbc;	/* source 0 reads an AFBC frame (H713_VIDEO_CTRL_AFBC) */''')

# stop clears the flag
ed('''	h->osd_on = false;
	h->video_active = false;
}''', '''	h->osd_on = false;
	h->video_active = false;
	h->video_afbc = false;
}''')

# formats + modifiers
ed('''static const u32 h713_afbd_video_formats[] = {
	DRM_FORMAT_NV12,
	DRM_FORMAT_NV16,
};''', '''static const u32 h713_afbd_video_formats[] = {
	DRM_FORMAT_NV12,
	DRM_FORMAT_NV16,
	DRM_FORMAT_YUV420_8BIT,	/* AFBC frames of the video engine only */
};''')
ed('''static void h713_afbd_build_video_info(u32 *rec, unsigned int w,
				       unsigned int h, unsigned int stride,''', '''static const u64 h713_afbd_video_modifiers[] = {
	DRM_FORMAT_MOD_LINEAR,
	H713_AFBC_MODIFIER,
	DRM_FORMAT_MOD_INVALID,
};

static bool h713_afbd_video_format_mod_supported(struct drm_plane *plane,
						 u32 format, u64 modifier)
{
	if (format == DRM_FORMAT_YUV420_8BIT)
		return modifier == H713_AFBC_MODIFIER;
	return modifier == DRM_FORMAT_MOD_LINEAR;
}

static void h713_afbd_build_video_info(u32 *rec, unsigned int w,
				       unsigned int h, unsigned int stride,''')
ed('''				       h713_afbd_video_formats,
				       ARRAY_SIZE(h713_afbd_video_formats),
				       NULL, DRM_PLANE_TYPE_OVERLAY,''', '''				       h713_afbd_video_formats,
				       ARRAY_SIZE(h713_afbd_video_formats),
				       h713_afbd_video_modifiers,
				       DRM_PLANE_TYPE_OVERLAY,''')
ed('''	.atomic_get_property = h713_afbd_video_get_property,
};''', '''	.atomic_get_property = h713_afbd_video_get_property,
	.format_mod_supported = h713_afbd_video_format_mod_supported,
};''')

# the diagnostic line
ed('''	if (!ring)
		drm_info(&h->drm,
			 "V8: video plane %p4cc fb %ux%u''', '''	if (!ring && afbc)
		drm_info(&h->drm, "V8: video plane AFBC fb %ux%u src y %u h %u base %08x crop_top %u rec %u published %d\\n",
			 fb->width, fb->height, new_state->src_y >> 16, hgt, y,
			 afbc_crop_top, afbc_rec, published);
	else if (!ring)
		drm_info(&h->drm,
			 "V8: video plane %p4cc fb %ux%u''')

# AFBC: the firmware programs no strides for a compressed record, so the chroma-stride marker never comes back;
# wait for its compressed-mode bit in VIDEO_CTRL instead (NRWinNode_AfbdConfigure sets bit 31).
ed('''		if (published && h713_afbd_wait_wce(h))
			drm_err(&h->drm,''', '''		if (published && afbc) {
			u32 ctrl;

			if (readl_poll_timeout(h->regs + AFBD_VIDEO_CTRL, ctrl,
					       ctrl & BIT(31), 100,
					       H713_WCE_TIMEOUT_US))
				drm_warn(&h->drm, "AFBC: firmware did not switch source 0 to compressed within %u ms (CTRL %08x)\\n",
					 H713_WCE_TIMEOUT_US / 1000, ctrl);
			else
				drm_info(&h->drm, "AFBC: firmware switched source 0 to compressed (CTRL %08x)\\n", ctrl);
		} else if (published && h713_afbd_wait_wce(h))
			drm_err(&h->drm,''')
# park VIDEO_CTRL without bit 31 for the AFBC marker
ed('''		writel(0, h->regs + AFBD_VIDEO_C_STRIDE);
		/*
		 * The record keeps''', '''		writel(0, h->regs + AFBD_VIDEO_C_STRIDE);
		if (afbc)
			writel(h->video_ctrl_idle & ~BIT(31), h->regs + AFBD_VIDEO_CTRL);
		/*
		 * The record keeps''')

open(P, 'w').write(src)
print('ok')
