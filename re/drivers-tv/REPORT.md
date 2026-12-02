# HY450 TV, display and media kernel drivers: offline RE (July build, 2026-12-01)

[C] means confirmed (disassembly, rc, DT or CIL). [I] means inferred.

Raw data is in this folder: dis/*, 01_survey … 13_tvtop.txt.

## Load order
| Stage | Modules |
|---|---|
| vendor_boot | sunxi_addr, sunxi-ve, sunxi_tvtop, backlight, google-ve [C] |
| post-fs | tvtop, vs_io_helper, ge2d_dev, decd, then `tvfe 1`, then sunxi_dtmbip [C] |
| late-fs (init.tv_input.rc) | hidtvreg, cpu_comm, demux, mcu_comm, snd_alsa_trid [C] |
| **Not loaded** [I, strong] | vf-test, dma-buf-test-exporter, bufmem_dev, ci_dev, tvutils, logger. They appear only in modules.load, which Android 11's second-stage init does not read. |

tvserver runs as root [C].

## Modules
| Module | Role | Node / mode / SELinux | Key ioctls / issues |
|---|---|---|---|
| hidtvreg_dev | TV303 registers | /dev/hidtvreg 0777, dtv_device | 0x1700 ioremap(user PA) read; 0x5f04 cache ops on a user VA list; mmap of any pgoff [C] |
| cpu_comm_dev | ARM↔MIPS mailbox, shared memory at 0x4E300000 (5 MB) | /dev/cpu_comm 0777, graphics_device | magic 0x7f: call/notify, SMM alloc, 0x7f14 address translate, 0x7f22 reset, 0x7f39 register R/W (4-register whitelist); mmap unbounded [C] |
| mcu_comm_dev | messages to the ARISC/CPUS core | /dev/mcu_comm 0777, graphics_device | 0xc0845f01 send, 0xc0845f02 receive [C] |
| demux_dev | TS demux/CIP | /dev/demux 0777, dtv_device | table of 86 handlers, bounds-checked; **mmap length unchecked** [C] |
| sunxi_dtmbip | DTMB demodulator | /dev/dtmbip 0777, dtv_device | register read with a user u16 offset against a 16 KB map (OOB); 8 MB ION alloc [C]. Unused on a projector [I] |
| ge2d_dev | OSD/FB, AFBD, LVDS, backlight PWM, DLPC3435 i2c | /dev/ge2d 0770 system | fbdev ioctls plus custom 'F'/'G' ioctls; mmap bounded [C] |
| decd | display decoder/AFBD | /dev/decd 0770 system | 'd' ioctls 0, 1, 7–10 [C] |
| sunxi_tvtop | TV power domains, clocks, resets | sysfs tvfe/tvcap/tvdisp (write only) | — |
| vs_io_helper | io_accessor exports for other modules | — | — |
| snd_alsa_trid | Trident audio bridge (I2S/SPDIF/ARC) | ALSA "Trid PCM"; trid_audio 0600 [I] | 0x6666 init/deinit [C] |
| sunxi-ve | Cedar VE | /dev/cedar_dev 0666, cedar_device | 0x101–0x611 range; **mmap remaps a fixed PFN for the user-given length** [C] |
| google-ve | VP9/AV1 decoder | /dev/cedar_go 0666, cedar_device | same mmap flaw [C] |
| backlight | backlight class | sysfs | unused [I] |
| vf-test | CPU DVFS test | /sys/class/vf_test freq/volt 0644 | raw clk_set_rate and regulator_set_voltage [C]; not loaded [I] |
| dma-buf-test-exporter | Mali test exporter | /dev/dma_buf_te | not loaded [I] |

## Security findings, by severity
1. **The Cedar VE mmap (cedar_dev and cedar_go) reaches all physical RAM.** It only checks pgoff < 0x100000, then maps for the user-supplied length. Reachable from mediacodec, mediaserver, **priv_app**, system_app and hal_camera; not from untrusted_app [C].
2. **The demux mmap length is unchecked.** hidtvreg and cpu_comm accept any pgoff [C].
3. **Kernel hang or reboot is reachable from priv_app or the HALs** (panic_on_oops=1 turns an oops into a reboot):
   - cpu_comm 0x7f14 with a bad mode hits `b .`, an unkillable spin [C].
   - hidtvreg 0x1700 on a RAM address oopses on NULL [I].
   - hidtvreg 0x5f04 does cache ops on any address [C/I].
   - The dtmbip register read is out of bounds [C].
4. **Overclocking:** VE frequency ioctl 0x107 accepts 100–900 MHz with no voltage change (the DT maximum is 600 MHz). google-ve accepts 100–700 MHz [C].
5. **Info leak:** cpu_comm 0x7f14 mode 2 leaks kernel virtual addresses [I].
6. **Test modules** vf-test and dma_buf_te ship in production but are probably not loaded [I].

## Audio
- **Lip-sync:** ALSA "DelayLine1–4 Time Set" takes 0–500 ms per output, converted to samples at about 48 kHz. **This is the lip-sync control (tinymix, root)** [C]. There is no range check [I].
- **Other mixer controls:** "ARC source selector" and the mspowaout source enum [C].
- **Not in the kernel:** EQ, bass/treble and volume DSP live in the coprocessor or tvserver [I].

## Video engine
- devfreq uses the "userspace" governor with OPPs 300/400/576/600 MHz, and the VE is a cooling device [C].
- Ioctl 0x107 bypasses devfreq. There is no boost logic.

## Power
- `tvfe 1` enables more than the DTMB block: CIP/TSA/MPG/ADC **plus the audio clocks** (audio_cpu/umac/ihb). Don't remove it [C/I].
- The DTMB 120 MHz clock only runs while /dev/dtmbip is open.
- Idle cost is small: ge2d LVDS reset thread, demux kthread, snd systimer [I].

## Hardening (service.sh, reversible)
- hidtvreg, sunxi_memremap, cpu_comm, demux, mcu_comm → `chown system:media` and `chmod 0660`. Then verify picture, PQ, CEC and lights [I].
- cedar_dev and cedar_go → `chown media:camera` and `chmod 0660`. Then test video playback in apps [I].
- dtmbip → `chmod 0600`, or drop its insmod [I].
- Keep the test modules unloaded.

## Do not touch
- Writes to tvfe, tvcap or tvdisp.
- mipsloader.
- These ioctls:
  - cpu_comm 0x7f22, 0x7f39, and 0x7f14 with a bad mode
  - hidtvreg 0x1700 and 0x5f04
  - VE frequency above 600 MHz
  - trid_audio 0x6666
- vf-test.
- rmmod of any TV module while tvserver is running.
