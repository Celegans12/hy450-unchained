# FAQ

Short answers, with links to the long ones.

- [Is my HY450 spying on me?](#is-my-hy450-spying-on-me)
- [Is it being used as a residential proxy?](#is-it-being-used-as-a-residential-proxy)
- [Do I need root to clean it up?](#do-i-need-root-to-clean-it-up)
- [My picture has yellow or brown spots. What happened?](#my-picture-has-yellow-or-brown-spots-what-happened)
- [Can't I just lower the brightness in the menu?](#cant-i-just-lower-the-brightness-in-the-menu)
- [Will a better fan let me keep full brightness?](#will-a-better-fan-let-me-keep-full-brightness)
- [Can I overclock it?](#can-i-overclock-it)
- [Can I make the fan quieter in software?](#can-i-make-the-fan-quieter-in-software)
- [Does Android 17 run on it yet?](#does-android-17-run-on-it-yet)
- [Why Android TV and not Google TV?](#why-android-tv-and-not-google-tv)
- [Isn't 64-bit a bad idea on 2 GB of RAM?](#isnt-64-bit-a-bad-idea-on-2-gb-of-ram)
- [Why not just use the open Panfrost driver?](#why-not-just-use-the-open-panfrost-driver)
- [I found an "HY450 firmware" online. Can I flash it?](#i-found-an-hy450-firmware-online-can-i-flash-it)
- [Can you send me the firmware / the backup / the keys?](#can-you-send-me-the-firmware--the-backup--the-keys)
- [What's the worst mistake I can make?](#whats-the-worst-mistake-i-can-make)

### Is my HY450 spying on me?

It reports home. The stock firmware ships telemetry that sends app usage, boot times, the serial number and
the MAC address to the vendor, and an ad SDK that shows ads on the Home key and the screensaver. Nothing we found
records the microphone or the camera, because there is no microphone or camera. Details:
[security findings](security-findings.md).

### Is it being used as a residential proxy?

Not on our unit: we found no proxy module on two firmware versions (February and July 2025). But the app store
can install and launch anything its server sends, without asking, and a sibling model ships a proxy SDK from a
company whose name matches our firmware's build user. That's a loaded gun on the table, not a smoking one. How to
check your own unit and close the door: [malware and residential proxies](malware-and-residential-proxies.md).

### Do I need root to clean it up?

For the most important part, no. The vendor signed the system with Google's public *test* key, so anyone can
build an app that gets system rights. Our HY450 Guard app uses that to disable the store, the updaters, the ad
SDK and the telemetry, and keeps them disabled. Root (Magisk) is needed for the deeper fixes such as stubbing
the root backdoors and locking the device nodes. See [defanging the stock firmware](defanging-stock-firmware.md).

### My picture has yellow or brown spots. What happened?

The polariser film on the heat-insulation glass between the LED and the LCD is cooking. It absorbs more than half
of the light and turns it into heat, and both the heat and the light break it down over time. It's the most
common way these projectors die. The fix is to run the LED a bit dimmer, and to replace the glass if it's already
damaged (it's a cheap part). See [brightness and screen burn](brightness-and-screen-burn.md).

### Can't I just lower the brightness in the menu?

No, and this surprised us too. The menu setting writes to a backlight control that isn't wired to the LED. We
tested it: halving the value made no visible difference. The only way to lower the LED current is a small
trimmer on the LED driver board, which you reach through a hole in the bottom of the case. The exact spot and the
procedure are in [brightness and screen burn](brightness-and-screen-burn.md).

### Will a better fan let me keep full brightness?

Only partly. Better airflow lowers the film's temperature, but the light itself also damages it, and that part
doesn't care about fans. Our plan is better cooling *and* a smaller brightness cut (around 15–20 % instead of
30 %). And there's no quieter-but-stronger fan in this size: more air means more noise. See
[cooling and fan](cooling-and-fan.md).

### Can I overclock it?

Don't. The stock CPU already runs at 1512 MHz at 1.10 V, close to the regulator's 1.16 V limit. The same CPU
cores on the H618 freeze at 1.6–1.75 GHz, and the H713 mainline project saw memory corruption at just 1416 MHz on
a sibling board. There's no real GPU overclock result for this chip at all. A heatsink helps the chip *hold* its
stock clocks, which is the useful part. See [hardware](hardware.md#overclocking-what-we-found-and-why-we-wont).

### Can I make the fan quieter in software?

No. It's a fixed-speed 12 V blower switched on and off together with the LED. The speed setting the driver
exposes doesn't change the RPM, and there's no temperature sensor in the loop. Its only automatic job is a
stall guard, and that only powers the projector off while it's still booting. Once Android is up, a stalled fan
just writes "fan error" to a log file and fires a broadcast nobody listens to. So never slow the fan down with a
resistor, and if it ever goes quiet, switch the projector off yourself.
See [cooling and fan](cooling-and-fan.md).

### Does Android 17 run on it yet?

Not yet. The kernel, the GPU drivers and the Android 17 build are coming together; the first boot will happen
over USB into RAM, with the eMMC untouched. We'll update the README when the logo shows up on the wall, not
before. See [Android 17](android-17.md) and [mainline Linux](mainline-linux.md).

### Why Android TV and not Google TV?

Google TV (and the certified Google apps on Android TV) are licensed only to device makers who pass Google's
certification. AOSP Android TV is open, and it's what the raspberry-vanilla project's TV template builds. You get
the TV launcher and the lean-back interface; Google's apps are an optional extra you'd sort out yourself.

### Isn't 64-bit a bad idea on 2 GB of RAM?

It's a fair worry, and you'll sometimes hear that "Google recommends 32-bit for 2–4 GB devices". That's a mix-up.
The Android 17 compatibility rules say *handheld* devices with less than 2 GB must ship a single ABI (64-bit only
or 32-bit only, not both), and they recommend 32-bit only for devices that declare themselves low-RAM. The big
memory saving comes from not running two app launchers (zygotes) side by side, and 64-bit-only gets that too.
Our GPU drivers are 64-bit and the build template is 64-bit-only, so we go 64-bit only and tune for low memory.
See [Android 17](android-17.md#32-bit-or-64-bit).

### Why not just use the open Panfrost driver?

We built it (Mesa 26.3.1 for Android 17) and it will be the first thing we boot, because it's open and easy to
debug. But on a single-core Mali-G31 the closed Arm driver is still the safer bet for app compatibility and
features, so we ported its kernel half to Linux 6.18 as well. Long version: [GPU drivers](gpu-drivers.md).

### I found an "HY450 firmware" online. Can I flash it?

Check the board name first. Ours is `h716m-tuna_p3`. A lot of firmware labelled "HY450" is for a different chip.
Confusingly, one image sold as "H726" turns out to be for our board. Flashing the wrong board's image is the
quickest way to a brick. See [firmware internals](firmware-internals.md).

### Can you send me the firmware / the backup / the keys?

No. Vendor firmware isn't ours to redistribute. Our eMMC backup contains our unit's HDCP keys and serial number.
Our OTA signing key stays private, or it'd be as useless as the vendor's public test key. Everything we *can*
share (scripts, patches, findings) is here.

### What's the worst mistake I can make?

Changing anything without a full eMMC backup. After that, in no particular order: switching the A/B slot by hand,
running `fastboot oem lock`, hand-editing the U-Boot environment partitions, flashing another board's image, and
cutting into the case while it's plugged into the mains. [Backup and recovery](backup-and-recovery.md) explains why
each one bites.
