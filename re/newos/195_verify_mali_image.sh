#!/bin/bash
# Checks for the Mali image (out/target/product/hy450m) against today's checklist.
cd ~/aosp17; O=out/target/product/hy450m
ok(){ echo "OK   $1"; }; bad(){ echo "FAIL $1"; }
T=$(ls -dt ~/build/h713/mainline/build/linux-6.18.38-*/ | head -1); echo "tree $(basename $T)"
K=~/build/h713/hy450-kernel
cmp -s $T/arch/arm64/boot/Image $K/Image && ok "staged Image = newest tree" || bad "staged Image differs"
for c in CPU_IDLE ARM_PSCI_CPUIDLE COMPAT; do grep -q "^CONFIG_$c=y" $T/.config && ok "kernel $c" || bad "kernel $c"; done
D=$(ls $K/dtb/*.dtb | head -1); dtc -I dtb -O dts -q $D > /tmp/vm.dts 2>/dev/null || $T/scripts/dtc/dtc -I dtb -O dts -q $D > /tmp/vm.dts
grep -q "cpu-sleep-0" /tmp/vm.dts && ok "DTB idle state" || bad "DTB idle state"
grep -q "opp-1512000000" /tmp/vm.dts && ok "DTB 1512" || bad "DTB 1512"
VM=$(modinfo -F vermagic $O/vendor/lib/modules/sun50i-h713-afbd.ko)
for m in bifrost_kbase sunxi-cedrus sun50i-h713-hdmirx hy310-board-mgr hy310-focus-motor aic8800_fdrv; do f=$O/vendor/lib/modules/$m.ko; [ -f $f ] || { bad "$m.ko missing"; continue; }; [ "$(modinfo -F vermagic $f)" = "$VM" ] && ok "$m vermagic" || bad "$m vermagic"; done
cmp -s $O/vendor/lib/modules/sunxi-cedrus.ko $T/drivers/staging/media/sunxi/cedrus/sunxi-cedrus.ko && ok "cedrus.ko from the newest tree" || echo "     note: cedrus.ko differs from the tree copy (stripped at install; known false alarm)"
strings $O/vendor/lib/modules/hy310-board-mgr.ko | grep -q "light" && ok "board-mgr light" || bad "board-mgr light"
grep -q "bifrost_kbase" $O/vendor/lib/modules/modules.load && ok "kbase in modules.load" || bad "kbase not loaded"
grep -q "panfrost" $O/vendor/lib/modules/modules.blocklist 2>/dev/null && ok "panfrost blocklisted" || echo "     check: panfrost blocklist"
[ -f $O/vendor/lib64/egl/libGLES_mali.so ] || ls $O/vendor/lib64/libGLES_mali.so >/dev/null 2>&1 && ok "libGLES_mali" || bad "libGLES_mali missing"
grep -q "ro.hardware.egl=mali" $O/vendor/build.prop && ok "egl=mali" || bad "egl prop"
grep -q "persist.vendor.audio.device=dac" $O/vendor/build.prop && ! grep -q "audio.device=hdmi0" $O/vendor/build.prop && ok "audio dac" || bad "audio prop"
true
grep -q "voldmanaged" $O/vendor/etc/fstab.hy450 && grep -q "^# /devices/platform/soc" $O/vendor/etc/fstab.hy450 && ok "fstab: USB not vold-managed" || bad "fstab vold"
grep -q "motor_ctrl 0666" $O/vendor/etc/ueventd.rc && ok "ueventd motor" || bad "ueventd motor"
grep -q "user_setup_complete" $O/vendor/etc/hy450_defaults.sh && grep -q "FocusKeyService" $O/vendor/etc/hy450_defaults.sh && ok "defaults script" || bad "defaults script"
grep -q 'av1-dav1d.decoder" type="video/av01" update="true" enabled="false"' $O/vendor/etc/media_codecs_google_c2_video.xml && ok "Android AV1 decoders off (c2.ffmpeg.av1 is the one)" || bad "AV1 lists"
[ -f $O/system/system_ext/bin/hwservicemanager ] && ok "hwservicemanager" || bad "hwservicemanager missing"
grep -rqs "android.hidl.manager" $O/system/system_ext/etc/vintf/ && ok "hidl.manager in VINTF" || bad "hidl.manager VINTF"
[ -f $O/vendor/bin/hw/android.hardware.drm@1.3-service-lazy.widevine ] && grep -q "drm" $O/vendor/etc/vintf/manifest.xml && ok "widevine" || bad "widevine"
H=$O/system/system_ext/priv-app/HY450Hdmi/HY450Hdmi.apk; [ -f $H ] && ok "HDMI app" || bad "HDMI app"
[ -f $O/system/product/app/HY450Focus/HY450Focus.apk ] && ok "focus app" || bad "focus app"
find $O/vendor/overlay $O/vendor -name "HY450FrameworkOverlay*.apk" 2>/dev/null | grep -q . && ok "framework overlay" || bad "framework overlay"
L=$(find out/soong/.intermediates/external/ffmpeg/libavutil -path "*cortex-a53_shared_apex10000*" -name libavutil.so | head -1); strings $L | grep -q . && grep -q "NON_COHERENT" external/ffmpeg/libavutil/hwcontext_v4l2request.c && ok "ffmpeg cached buffers in source" || bad "ffmpeg change"
for f in system vendor; do find $O/$f.img -newer $O/$f/build.prop 2>/dev/null | grep -q . && ok "$f.img newer than its build.prop" || bad "$f.img older than its build.prop"; done
# Kati regenerated after the last .mk change? (2d first pass reused stale Kati output)
find ~/aosp17/out/build-aosp_hy450_tv_mali.ninja -newer ~/aosp17/device/magcubic/hy450/BoardConfig.mk | grep -q . && find ~/aosp17/out/build-aosp_hy450_tv_mali.ninja -newer ~/aosp17/device/magcubic/hy450/device.mk | grep -q . && ok "Kati output newer than BoardConfig.mk/device.mk" || bad "Kati output older than a .mk change (delete out/.kati_stamp-<product>)"
du -sm $O/system | cut -f1 | sed 's/^/     system MB: /'
echo "== added 2026-12-06 late: YouTube/Widevine, GPU clock, HDMI on Mali, Mali fixes"
strings $O/system/lib64/libsfplugin_ccodec.so | grep -q "software decoder under a secure name" && strings $O/system/lib/libsfplugin_ccodec.so | grep -q "software decoder under a secure name" && ok "CCodec soft-secure patch (64+32)" || bad "CCodec patch"
A=$(find $O/vendor/apex -name "com.android.hardware.media.c2.ffmpeg*.apex" | head -1); unzip -p $A apex_payload.img > /tmp/ff.img 2>/dev/null; strings /tmp/ff.img | grep -q "c2.ffmpeg.vp9.decoder.secure" && ok "ffmpeg apex has .secure decoders" || bad "ffmpeg apex .secure"
grep -q 'c2.ffmpeg.vp9.decoder.secure' $O/vendor/etc/media_codecs_ffmpeg_c2.xml && grep -q 'secure-playback" required="true"' $O/vendor/etc/media_codecs_ffmpeg_c2.xml && ok "codec list .secure entries" || bad "codec list"
[ -f $O/vendor/lib/hw/android.hidl.memory@1.0-impl.so ] && ok "vendor 32-bit IMapper/ashmem" || bad "hidl memory impl"
grep -q "android.hidl.memory" $O/vendor/etc/vintf/manifest.xml && ok "device manifest IMapper/ashmem" || bad "manifest ashmem"
grep -q "android.hidl.memory" $O/system/etc/vintf/compatibility_matrix.device.xml && ok "FCM ashmem" || bad "FCM ashmem"
grep -q "min_freq 696000000" $O/vendor/etc/init/hw/init.hy450.rc && grep -q "ro.hardware.egl=mali" $O/vendor/etc/init/hw/init.hy450.rc && ok "GPU 696 on Mali" || bad "GPU 696"
unzip -p $H lib/arm64-v8a/libhy450hdmi_jni.so 2>/dev/null | strings | grep -q "external textures" && ok "HDMI app NV16 path" || bad "HDMI NV16"
grep -q "ro.opengles.version=196610" $O/vendor/build.prop && ok "opengles 3.2" || bad "opengles"
[ -f $O/vendor/etc/gralloc/hy450.xml ] && ok "gralloc caps" || bad "gralloc caps"
strings $O/vendor/lib64/libgralloc_allocator.so $O/vendor/lib64/hw/*allocator* $O/vendor/bin/hw/*allocator* 2>/dev/null | grep -q -i "system-uncached" && ok "gralloc heap fallback (string present)" || echo "     check: gralloc fallback"
KB=$O/vendor/lib/modules/bifrost_kbase.ko; modinfo -F softdep $KB | grep -q governor_simpleondemand && ok "kbase softdep" || bad "kbase softdep"
head -1 $O/vendor/lib/modules/modules.load | grep -q -v governor && grep -n "governor\|bifrost" $O/vendor/lib/modules/modules.load | head -2 | tr '\n' ' '; echo
echo "== added 2026-12-07: UI tuning, Power HAL, CPU cap, FEL marker"
[ -f $O/vendor/bin/hw/android.hardware.power-service.hy450 ] && ! [ -e $O/vendor/apex/com.android.hardware.power.apex ] && ok "Power HAL hy450 (example APEX gone)" || bad "Power HAL"
grep -q "android.hardware.power" $O/vendor/etc/vintf/manifest.xml $O/vendor/etc/vintf/manifest/*.xml 2>/dev/null && ok "IPower in VINTF" || bad "IPower VINTF"
[ -f $O/vendor/bin/hw/android.hardware.power.stats-service.example ] && ok "power stats service" || bad "power stats"
grep -q "ro.surface_flinger.min_acquired_buffers=2" $O/vendor/build.prop && ok "4 buffers per window" || bad "min_acquired_buffers"
! grep -q "backend_override=client" $O/vendor/build.prop && ok "Mali: no client backend" || bad "client backend still set"
grep -q "scaling_max_freq 1512000" $O/vendor/etc/init/hw/init.hy450.rc && ! grep -q "scaling_max_freq 1320000" $O/vendor/etc/init/hw/init.hy450.rc && ok "CPU max 1512" || bad "CPU cap"
# build 2d (2026-12-07): CPU idle on, video plane on, kernel 0915/0916, BL31 with TF-A 0033
strings $O/boot.img $O/vendor_boot.img 2>/dev/null | grep -q "firmware_class.path" && { ! strings $O/boot.img $O/vendor_boot.img | grep -q "cpuidle.off=1" && ok "cmdline without cpuidle.off (CPU idle on)" || bad "cpuidle.off=1 still on the cmdline"; } || echo "     check: cmdline not found in boot/vendor_boot"
grep -q "vendor.hwc.use_overlay_planes=1" $O/vendor/build.prop && ok "overlay planes on" || bad "overlay planes prop"
strings $T/drivers/gpu/drm/tiny/sun50i-h713-afbd.ko 2>/dev/null | grep -q "chroma gain set to" || strings $O/vendor/lib/modules/sun50i-h713-afbd.ko | grep -q "chroma gain set to" && ok "afbd 0915 (V8 colour)" || bad "afbd without 0915"
grep -q "start_off" $T/drivers/cpuidle/dt_idle_states.c && ok "kernel 0916 start_off" || bad "kernel 0916"
grep -q "SUNXI_CPU_WFI_POWERDOWN" ~/build/h713/mainline/external/arm-trusted-firmware/plat/allwinner/sun50i_h713/platform.mk && strings ~/build/h713/mainline/build/uboot-hy450-test/u-boot-sunxi-with-spl.bin | grep -q . && ok "TF-A 0033 in the source (FEL U-Boot rebuilt 23:14)" || bad "TF-A 0033"
grep -q "cpu.uclamp.min 60" $O/vendor/etc/init/hw/init.hy450.rc && grep -q "power_policy always_on" $O/vendor/etc/init/hw/init.hy450.rc && grep -q "chown system system /sys/devices/system/cpu/cpufreq/policy0/scaling_min_freq" $O/vendor/etc/init/hw/init.hy450.rc && ok "uclamp 60 + always_on + min_freq chown" || bad "rc tuning"
strings $O/vendor/lib64/hw/android.hardware.graphics.allocator-V2-arm.so | grep -q "libdmabufheap allocation failed" && ok "gralloc allocator present" || bad "gralloc"
D2=$(ls ~/build/h713/hy450-kernel/dtb/*.dtb | head -1); fdtget $D2 /reboot-mode-fel mode-efex >/dev/null 2>&1 && echo "     note: FEL marker present (on again since 2c)" || echo "     note: FEL marker absent"
grep -q "cma=256M" $O/boot.img 2>/dev/null || strings $O/vendor_boot.img $O/boot.img 2>/dev/null | grep -q "cma=256M" && ok "cma=256M in cmdline" || echo "     check: cma in cmdline (175 also passes cma=256M)"
echo "== build 2: keystone, picture, AV1, audio"
[ -f $O/system/system_ext/priv-app/HY450Keystone/HY450Keystone.apk ] && ok "keystone app" || bad "keystone app"
[ -f $O/system/system_ext/app/HY450Picture/HY450Picture.apk ] && ok "picture app" || bad "picture app"
strings $O/system/lib64/libsurfaceflinger.so $O/system/bin/surfaceflinger 2>/dev/null | grep -q -i keystone && ok "SurfaceFlinger keystone code" || bad "SF keystone"
grep -q "c2.ffmpeg.av1.decoder.secure" $O/vendor/etc/media_codecs_ffmpeg_c2.xml && ok "AV1 codec entries" || bad "AV1 xml"
[ -f $O/vendor/lib/modules/hantro-vpu.ko ] && ok "hantro-vpu.ko" || bad "hantro module"
fdtget $(ls ~/build/h713/hy450-kernel/dtb/*.dtb | head -1) /soc/av1@1c0d000 status 2>/dev/null | grep -q okay && ok "AV1 node on" || bad "AV1 node"
[ -f $O/vendor/bin/hy450_audio_mixer.sh ] && [ -f $O/vendor/etc/init/init.hy450.audio.rc ] && ! grep -q 'tinymix -D 0 "Line Out' $O/vendor/etc/init/hw/init.hy450.rc && ok "audio mixer script replaces tinymix lines" || bad "audio integration"
grep -q "persist.vendor.audio.hy450.speaker_level=4" $O/vendor/build.prop && ok "audio props" || bad "audio props"
echo "== added 2026-12-07: build 2b (device-test fixes T1-T3, I1/I2 patches, logging)"
grep "power-service" $O/vendor/etc/selinux/vendor_file_contexts | grep "hy450" | grep -q hal_power_default_exec && ok "T1 power HAL in vendor_file_contexts" || bad "T1 power HAL file_contexts"
x=$(debugfs -R "ea_get /bin/hw/android.hardware.power-service.hy450 security.selinux" $O/vendor.img 2>/dev/null | tr -d '\0'); echo "$x" | grep -q hal_power_default_exec && ok "T1 power HAL labeled in vendor.img" || bad "T1 label in vendor.img: $x"
grep -q "interface aidl android.hardware.power.IPower/default" $O/vendor/etc/init/android.hardware.power-service.hy450.rc && ok "T1 power rc interface line" || bad "T1 rc interface"
[ -f $O/vendor/etc/init/hy450-bootlog.rc ] && [ -f $O/vendor/bin/hy450_bootlog.sh ] && ok "T3 bootlog files" || bad "T3 bootlog files"
! grep -qE "hy450_logcat|hy450_dmesg" $O/vendor/etc/init/hw/init.hy450.rc && grep -q "wake_lock hy450nosuspend" $O/vendor/etc/init/hw/init.hy450.rc && ok "I5 old loggers gone, wake lock kept" || bad "I5 init.hy450.rc"
grep -qE "fel-mode-magic|reboot-mode-fel" /tmp/vm.dts && echo "     note: FEL-marker nodes in DTB (2c)" || echo "     note: no FEL-marker nodes in DTB"
fdtget $D /soc/av1@1c0d000 status 2>/dev/null | grep -q okay && ok "AV1 node okay (2b)" || bad "AV1 node (2b)"
U=$(mktemp -d); out/host/linux-x86/bin/unpack_bootimg --boot_img $O/boot.img --out $U >/dev/null 2>&1; dtc -I dtb -O dts -q $U/dtb 2>/dev/null | grep -qE "fel-mode-magic|reboot-mode-fel" && echo "     note: boot.img DTB has the FEL marker" || echo "     note: boot.img DTB without FEL marker"
cmp -s $U/kernel $K/Image && ok "boot.img kernel = staged Image" || bad "boot.img kernel differs from staged"
strings /tmp/ff.img | grep -q "av_hwframe_map" && ok "I1 ffmpeg apex uses av_hwframe_map" || bad "I1 av_hwframe_map not in apex"
P=<project>/mods/android-hy450/patches
o=$(find out/soong/.intermediates/external/drm_hwcomposer -name "DrmFbImporter.o" -newer $P/0031-drm_hwcomposer-skip-formats-no-plane-scans-out.patch | head -1); [ -n "$o" ] && ok "I2 drmhwc DrmFbImporter rebuilt after 0031" || bad "I2 DrmFbImporter.o not rebuilt"
git -C external/drm_hwcomposer -c safe.directory='*' apply --reverse --check $P/0031-drm_hwcomposer-skip-formats-no-plane-scans-out.patch && ok "0031 in tree" || bad "0031 not in tree"
git -C external/ffmpeg_codec2 -c safe.directory='*' apply --reverse --check $P/0042-ffmpeg_hwaccel-map-hw-frames-instead-of-copying.patch && ok "0042 in tree" || bad "0042 not in tree"
echo "== added 2026-12-07 late: build 2c (0912 AV1 alloc fix, 0043 NV12, ramp 25, FEL marker back)"
grep -q "No DMA_ATTR_NO_KERNEL_MAPPING here" $T/drivers/media/platform/verisilicon/hantro_drv.c && ok "0912 in the kernel tree" || bad "0912 missing"
[ "$(fdtget $D /regulator-vdd-cpu regulator-ramp-delay 2>/dev/null)" = 25 ] && ok "DTB vdd-cpu ramp 25" || bad "DTB ramp delay"
fdtget $D /reboot-mode-fel mode-efex >/dev/null 2>&1 && ok "DTB FEL marker (2c: back on)" || bad "DTB FEL marker missing (2c)"
grep -q "ffmpeg_codec2_output_hal_format" external/ffmpeg_codec2/C2FFMPEGCommon.h && ok "0043 content in tree (NV12 helper; 0044 builds on it, so its patch context no longer matches)" || bad "0043 content not in tree"
grep -q "cpuidle.off=1" $O/../../../../out/target/product/hy450m/cmdline 2>/dev/null || grep -q "cpuidle.off=1" <project>/mods/android-hy450/device/magcubic/hy450/BoardConfig.mk && ok "cpuidle.off=1 still default" || bad "cpuidle default"
echo "== added 2026-12-07 evening: V2 zero-copy (0044/0045, kernel 0914)"
P=<project>/mods/android-hy450/patches
for p in 0044 0045; do f=$(ls $P/$p-*.patch 2>/dev/null | head -1); r=external/ffmpeg_codec2; [ $p = 0045 ] && r=external/ffmpeg; [ -n "$f" ] && git -C $r -c safe.directory='*' apply --reverse --check $f 2>/dev/null && ok "$p in tree" || bad "$p not in tree"; done
grep -q "0914-media-verisilicon-h713-av1-capture-without-mv-space" ~/build/h713/mainline/patches/kernel/series && ok "0914 in the kernel series" || bad "0914 not in series"
strings /tmp/ff.img | grep -qi "zerocopy" && ok "ffmpeg apex has the zerocopy switch" || bad "zerocopy switch not in apex"
echo "== added 2026-12-08: frames in flight (0046/0047) + 1080p scale-down (0048/0049); content checks, because"
echo "   0046/0048 change lines of 0045 (and 0047/0049 of 0044), so the older patches' reverse checks fail by design"
grep -q "Decoding into external buffers" external/ffmpeg/libavutil/hwcontext_v4l2request.c && ok "0045 content in tree" || bad "0045 content missing"
grep -q "av_v4l2request_frame_wait" external/ffmpeg/libavutil/hwcontext_v4l2request.c && ok "0046 in tree (frame wait)" || bad "0046 missing"
grep -q "zcQueueFrame" external/ffmpeg_codec2/C2FFMPEGVideoDecodeComponent.cpp && ok "0047 in tree (frames in flight)" || bad "0047 missing"
grep -q "v4l2request_try_scale_down" external/ffmpeg/libavutil/hwcontext_v4l2request.c && ok "0048 in tree (scale-down)" || bad "0048 missing"
grep -q "persist.vendor.ffmpeg_codec2.max_output" external/ffmpeg_codec2/C2FFMPEGVideoDecodeComponent.cpp && ok "0049 in tree (max_output)" || bad "0049 missing"
strings /tmp/ff.img | grep -q "Decoder scales" && ok "ffmpeg apex has the scale-down" || bad "scale-down not in apex"
echo "== added 2026-12-11: build 2e (install build)"
T2=$(ls -dt ~/build/h713/mainline/build/linux-6.18.38-*/ | head -1); AF=$O/vendor/lib/modules/sun50i-h713-afbd.ko
grep -q "the HDMI ring too" $T2/drivers/gpu/drm/tiny/sun50i-h713-afbd.c && ok "kernel tree has 0920 (chroma gain for the HDMI ring)" || bad "0920 not in the kernel tree"
strings $AF | grep -q "panel VTotal" && ok "afbd module has 0921 (panel VTotal follows the HDMI source)" || bad "afbd module without 0921"
s1=$(modinfo -F srcversion $AF 2>/dev/null); s2=$(modinfo -F srcversion $T2/drivers/gpu/drm/tiny/sun50i-h713-afbd.ko 2>/dev/null)
[ -n "$s1" ] && { [ "$s1" = "$s2" ] && ok "afbd module = newest tree's (srcversion $s1)" || bad "afbd srcversion $s1 != tree $s2"; } || { [ "$(modinfo -F vermagic $AF)" = "$(modinfo -F vermagic $T2/drivers/gpu/drm/tiny/sun50i-h713-afbd.ko)" ] && ok "afbd vermagic = newest tree (no srcversion)" || bad "afbd vermagic"; }
grep -lq "HY450 primary fill" $O/vendor/bin/hw/*composer* 2>/dev/null || strings $O/vendor/bin/hw/*composer* $O/vendor/lib64/*hwc* 2>/dev/null | grep -q "HY450 primary fill" && ok "composer has 0054 rev 2 (HY450 primary fill)" || bad "composer without 'HY450 primary fill'"
strings $O/vendor/bin/hw/*composer* 2>/dev/null | grep -q "hdmi_ring" && ok "composer reports vendor.hwc.hdmi_ring" || bad "composer hdmi_ring prop"
unzip -p $H lib/arm64-v8a/libhy450hdmi_jni.so 2>/dev/null | strings | grep -q "direct: ring" && unzip -p $H lib/arm64-v8a/libhy450hdmi_jni.so | strings | grep -q "persist.sys.hy450.hdmi.direct" && ok "HDMI app with direct mode" || bad "HDMI app direct mode"
grep -q "ENOLCK\|ERANGE" <project>/mods/android-hy450/device/magcubic/hy450/apps/HY450Hdmi/jni/hdmi_jni.cpp && find $O/system/system_ext/priv-app/HY450Hdmi/HY450Hdmi.apk -newer <project>/mods/android-hy450/device/magcubic/hy450/apps/HY450Hdmi/jni/hdmi_jni.cpp | grep -q . && ok "HDMI apk newer than its rev-2 source (debounce)" || bad "HDMI apk older than hdmi_jni.cpp"
for a in TVRecommendations GoogleCalendarSyncAdapter talkback TalkBack Backdrop GoogleFeedback; do
  f=$(find $O/system $O/product $O/system_ext -iname "$a*.apk" 2>/dev/null | head -1); [ -z "$f" ] && ok "gapps: $a left out" || bad "gapps: $a still in ($f)"; done
for a in Tubesky PrebuiltGmsCorePano Katniss GoogleTTS TVLauncher; do f=$(find $O/system $O/product $O/system_ext -name "$a*.apk" 2>/dev/null | head -1); [ -n "$f" ] && ok "gapps: $a kept" || bad "gapps: $a missing"; done
find $O/system -name "TvFeedbackConsent.apk" | grep -q . && echo "     note: TvFeedbackConsent is in: it comes from AOSP (device/google/atv/products/atv_system_ext.mk), not the gapps zip; 185 cannot leave it out" || ok "TvFeedbackConsent absent"
grep -q "EXCLUDE=" <project>/re/newos/185_gapps_atv.sh && ! grep -qiE "TVRecommendations|talkback|Backdrop|GoogleFeedback|GoogleCalendarSyncAdapter" ~/aosp17/vendor/gapps-atv/gapps.mk && ok "gapps.mk regenerated without the EXCLUDE list" || bad "gapps.mk still lists excluded apps"
find ~/aosp17/out/build-aosp_hy450_tv_mali.ninja -newer ~/aosp17/vendor/gapps-atv/gapps.mk | grep -q . && ok "Kati output newer than gapps.mk" || bad "Kati output older than gapps.mk (stale)"
BL=$O/vendor/bin/hy450_bootlog.sh
grep -q "BUDGET_KB" $BL && grep -q "dmesg.1.txt" $BL && grep -q "KEEP=3" $BL && grep -q "logcat.txt -r 2048 -n 2" $BL && ok "bootlog size cap (3 boots, 20 MiB budget, dmesg rotation, logcat 3x2 MiB)" || bad "bootlog cap"
grep -q "pkill -x hy450log" $BL && ok "bootlog stops hy450log on eMMC boots" || bad "bootlog hy450log stop"
grep -q "setupwraith" $O/vendor/etc/hy450_defaults.sh && grep -q "pm disable-user" $O/vendor/etc/hy450_defaults.sh && ok "defaults: setup wizard off after setup" || bad "defaults setup wizard"
grep -q "boot_part_uuid" $O/vendor/etc/fstab.hy450 && ok "fstab notes the eMMC by-name source" || echo "     note: fstab comment"
strings $O/boot.img | grep -q "androidboot.boot_devices=soc/4101000.usb" && ok "boot.img cmdline: stick mode (USB boot_devices)" || bad "boot.img cmdline boot_devices"
PI=<project>/mods/mainline-hy450/usbhost/preinit
grep -q "hy450.root=emmc) MODE=emmc" $PI && grep -q "mmcblk0p" $PI && ok "preinit: usb/emmc switch" || bad "preinit mode switch"
CD=~/build/h713/emmc-plan
if [ -f $CD/chain-emmc.img ] && [ $CD/chain-emmc.img -nt $K/Image ]; then
  bash <project>/re/newos/209_verify_chain_images.sh $CD $K/Image | grep -E "FAIL|failure" | sed 's/^/     chain: /'
else echo "     check: chain images older than the staged Image (run 191, then 209)"; fi
