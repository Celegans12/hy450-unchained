#!/usr/bin/env python3
# V8 diagnostics + 1088-row frames for sun50i-h713-afbd.c (2026-12-07). Usage: afbd_v8.py FILE
import sys
p = sys.argv[1]
s = open(p).read()

def rep(old, new, count=1):
    global s
    assert s.count(old) == count, ("anchor", old[:60], s.count(old))
    s = s.replace(old, new)

# 1) atomic_check: a memory frame may be up to one block taller than the mode (V2's 1088-row
#    decoder blocks for 1080p); the source rectangle must then be exactly the mode.
rep("""	    fb->width > mode->hdisplay ||
	    fb->height > mode->vdisplay ||
	    fb->pitches[1] != fb->pitches[0] ||""",
"""	    fb->width > mode->hdisplay ||
	    fb->height > (ring ? mode->vdisplay :
				 ALIGN(mode->vdisplay, H713_VIDEO_BLOCK)) ||
	    fb->pitches[1] != fb->pitches[0] ||""")

rep("""	if (fb->width != mode->hdisplay || fb->height != mode->vdisplay ||
	    fb->pitches[0] != fb->width ||
	    new_state->src_w != fb->width << 16 ||
	    new_state->src_h != fb->height << 16)
		return -EINVAL;""",
"""	/*
	 * HY450: a decoder block is allocated with its height rounded up to the
	 * macroblock (1920x1088 for 1080p, zero-copy decode) and carries the
	 * picture in its first mode-height rows; the chroma plane starts where
	 * the buffer's own layout says (fb offsets[1]), after the padding rows.
	 * The reader is programmed with the source rectangle, so such a frame
	 * is accepted when that rectangle is exactly the mode.
	 */
	if (fb->width != mode->hdisplay || fb->height < mode->vdisplay ||
	    fb->pitches[0] != fb->width ||
	    new_state->src_w != fb->width << 16 ||
	    new_state->src_h != mode->vdisplay << 16)
		return -EINVAL;""")

# 2) the firmware's record describes the picture, not the padded block
rep("""		published = h713_afbd_publish_video_info(h, fb->width,
							 fb->height,
							 fb->pitches[0], ring,""",
"""		published = h713_afbd_publish_video_info(h, fb->width,
							 ring ? fb->height : hgt,
							 fb->pitches[0], ring,""")

# 3) one log line per enable of a memory frame: addresses, layout and the chroma gain byte
rep("""	writel(H713_VIDEO_CTRL_ACTIVE & ~H713_VIDEO_CTRL_FORMAT,
	       h->regs + AFBD_VIDEO_CTRL);""",
"""	if (!ring)
		drm_info(&h->drm,
			 "V8: video plane %p4cc fb %ux%u src %ux%u pitch %u/%u offs %u/%u y %08x c %08x (c-y %u) gain %08x published %d\\n",
			 &fb->format->format, fb->width, fb->height, w, hgt,
			 fb->pitches[0], fb->pitches[1], fb->offsets[0],
			 fb->offsets[1], y, c, c - y,
			 readl(h->route_regs + 0x508), published);

	writel(H713_VIDEO_CTRL_ACTIVE & ~H713_VIDEO_CTRL_FORMAT,
	       h->regs + AFBD_VIDEO_CTRL);""")

# 4) sysfs (no debugfs in this kernel): video_regs (dump) and chroma_gain (PROC +0x508 [23:16], test knob)
rep("""static void h713_afbd_remove(struct platform_device *pdev)
{""",
"""/*
 * HY450 V8 diagnostics (2026-12-07). The kernel has no /dev/mem and no
 * debugfs, so the video plane's state is readable here:
 *   video_regs   source 0's registers, the route block's chroma gain word
 *                (PROC +0x508) and the VidDec record
 *   chroma_gain  the gain byte [23:16] of PROC +0x508; writing it is a test
 *                knob only (the firmware's SetSaturation owns the register)
 */
static ssize_t video_regs_show(struct device *dev,
			       struct device_attribute *attr, char *buf)
{
	struct h713_afbd *h = dev_get_drvdata(dev);
	static const u16 regs[] = {
		AFBD_VIDEO_CTRL, AFBD_VIDEO_SIZE_M1, AFBD_VIDEO_BLOCK_M1,
		AFBD_VIDEO_Y_STRIDE, AFBD_VIDEO_C_STRIDE, AFBD_VIDEO_CROP_Y,
		AFBD_VIDEO_CROP_C, AFBD_VIDEO_GATE, AFBD_VIDEO_RING_MUX,
		AFBD_VIDEO_Y0, AFBD_VIDEO_C0, AFBD_VIDEO_INFO0,
	};
	const u32 *rec = h->video_info;
	int i, n = 0;

	if (!h)
		return -ENODEV;
	n += sysfs_emit_at(buf, n, "active %d\\n", h->video_active);
	for (i = 0; i < ARRAY_SIZE(regs); i++)
		n += sysfs_emit_at(buf, n, "afbd+%03x %08x\\n", regs[i],
				   readl(h->regs + regs[i]));
	for (i = 0x500; i <= 0x50c; i += 4)
		n += sysfs_emit_at(buf, n, "route+%03x %08x\\n", i,
				   readl(h->route_regs + i));
	if (rec)
		for (i = 0; i < H713_VIDEO_INFO_WORDS; i++)
			n += sysfs_emit_at(buf, n, "rec[%d] %08x\\n", i, rec[i]);
	return n;
}
static DEVICE_ATTR_RO(video_regs);

static ssize_t chroma_gain_show(struct device *dev,
				struct device_attribute *attr, char *buf)
{
	struct h713_afbd *h = dev_get_drvdata(dev);

	if (!h)
		return -ENODEV;
	return sysfs_emit(buf, "0x%02x\\n",
			  (readl(h->route_regs + 0x508) >> 16) & 0xff);
}

static ssize_t chroma_gain_store(struct device *dev,
				 struct device_attribute *attr,
				 const char *buf, size_t count)
{
	struct h713_afbd *h = dev_get_drvdata(dev);
	u32 v, gain;
	int ret;

	if (!h)
		return -ENODEV;
	ret = kstrtou32(buf, 0, &gain);
	if (ret)
		return ret;
	if (gain > 0xff)
		return -EINVAL;
	v = readl(h->route_regs + 0x508);
	v = (v & ~GENMASK(23, 16)) | (gain << 16);
	writel(v, h->route_regs + 0x508);
	drm_info(&h->drm, "V8: chroma gain set to 0x%02x by hand (PROC +0x508 = %08x)\\n",
		 gain, readl(h->route_regs + 0x508));
	return count;
}
static DEVICE_ATTR_RW(chroma_gain);

static struct attribute *h713_afbd_attrs[] = {
	&dev_attr_video_regs.attr,
	&dev_attr_chroma_gain.attr,
	NULL,
};
ATTRIBUTE_GROUPS(h713_afbd);

static void h713_afbd_remove(struct platform_device *pdev)
{""")

open(p, "w").write(s)
print("patched", p)

s = open(p).read()
old = """		.pm		= pm_sleep_ptr(&h713_afbd_pm_ops),
	},"""
assert s.count(old) == 1
s = s.replace(old, """		.pm		= pm_sleep_ptr(&h713_afbd_pm_ops),
		.dev_groups	= h713_afbd_groups,
	},""")
open(p, "w").write(s)
print("dev_groups added")

# 5) the fix (measured 2026-12-07 21:52): for decoded video (memory frames) the firmware leaves the chroma gain byte
#    PROC +0x508 [23:16] at 0x00 = grey picture, also after SetSaturation 60 over the RPC. Writing 0x4c (stock's
#    resting value = SetSaturation 60) by hand gave colour, and the firmware kept it. So: on enable of a memory
#    frame, if the byte is 0, put stock's value there. Only a zero byte is replaced, so a value set by the
#    SetSaturation RPC (HDMI picture settings) is never overwritten.
s = open(p).read()
old = """	if (!ring)
		drm_info(&h->drm,"""
assert s.count(old) == 1
s = s.replace(old, """	if (!ring && !(readl(h->route_regs + 0x508) & GENMASK(23, 16))) {
		u32 v = readl(h->route_regs + 0x508);

		writel(v | (H713_VIDEO_GAIN_STOCK << 16), h->route_regs + 0x508);
	}
	if (!ring)
		drm_info(&h->drm,""")
old = "/* The video plane's zpos; a primary plane above it is the overlay. */"
assert s.count(old) == 1
s = s.replace(old, """/*
 * HY450: the chroma gain byte (PROC +0x508 [23:16]) a stock device rests at,
 * 0x4c = floor(60 * 1.28) = SetSaturation 60. With decoded video on the plane
 * the firmware leaves it at 0x00, a grey picture, even after the RPC;
 * written by hand it gives colour and stays (measured 2026-12-07).
 */
#define H713_VIDEO_GAIN_STOCK	0x4c

""" + old)
open(p, "w").write(s)
print("gain fix added")
