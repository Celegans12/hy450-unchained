# Brightness and screen burn: the hole trick

If you own a Magcubic HY450, this is the page to read first. These projectors develop yellow or brown spots in the picture after a few months, and the cause is too much light and heat on a cheap polariser film. The only fix that works is lowering the LED current with a trimmer on the LED driver board, which you can reach through a small hole in the bottom of the case without opening anything.

We describe the problem, why it happens, why the menu setting does not help, and exactly where to make the hole.

## Contents

- [The problem in one paragraph](#the-problem-in-one-paragraph)
- [What the spots look like](#what-the-spots-look-like)
- [Why the spots form](#why-the-spots-form)
- [Why the menu "Lamp" setting does not help](#why-the-menu-lamp-setting-does-not-help)
- [The hole trick](#the-hole-trick)
  - [What you need](#what-you-need)
  - [Where to make the hole](#where-to-make-the-hole)
  - [What is under the hole](#what-is-under-the-hole)
  - [Step by step](#step-by-step)
  - [How far to turn it](#how-far-to-turn-it)
- [Safety](#safety)
- [Can better cooling let us keep full brightness?](#can-better-cooling-let-us-keep-full-brightness)
- [Already have spots? The replacement part](#already-have-spots-the-replacement-part)
- [Dust spots versus burn spots](#dust-spots-versus-burn-spots)
- [The HY450C and other variants](#the-hy450c-and-other-variants)
- [Software experiments that do not work (and one that crashes)](#software-experiments-that-do-not-work-and-one-that-crashes)
- [FAQ](#faq)
- [Raw notes and sources](#raw-notes-and-sources)

## The problem in one paragraph

The HY450 is an "LCD + LED" projector. A bright white LED sits behind a small 4.5" LCD panel, and a lens projects the panel onto your wall. Between the LED and the LCD there is a piece of heat-insulation glass with a polariser film on it. That film is the weak point. Owners on the Russian 4PDA forum report brown or yellow spots after about two months of use (posts #66 to #70, #97, #100). The factory drives the LED hard, because brightness sells projectors. Turn the LED current down by about 30 % and the spots, according to the same owners, never appear (#70).

## What the spots look like

- Yellowish or brown patches that stay in the same place on the image, whatever you play.
- They are soft-edged and grow slowly over weeks.
- They are most visible on white or light grey scenes.
- Usually near the middle of the image, where the light is strongest.

If you see sharp, small, dark dots instead, read [Dust spots versus burn spots](#dust-spots-versus-burn-spots) before you panic.

## Why the spots form

A polariser is a film that lets through light vibrating in one direction and absorbs the rest. The LCD needs polarised light to work, so a polariser has to sit in front of it. In these budget projectors it is a cheap **iodine-PVA film** laminated on the heat-insulation glass between the LED and the LCD.

The numbers that matter:

| Fact | Value | Consequence |
|---|---|---|
| Share of the LED light the polariser absorbs | about 55 to 60 % | More than half of the light becomes heat **inside the film** |
| What damages iodine-PVA film | heat **and** light | Two separate ageing processes, not one |
| Light damage | photochemical, weighted toward blue | A white LED has a strong blue peak, so this matters |
| Where the light is strongest | centre of the beam | Spots start where the beam is densest |

So the film degrades in two ways at once:

1. **Thermal ageing.** The absorbed light heats the film. Hot iodine-PVA loses its dye and turns yellow or brown.
2. **Photochemical ageing.** Even at a fixed temperature, intense light (especially blue) breaks down the film over time.

Better cooling attacks the first process. Only less light attacks both. That is why we keep saying the LED current is the real fix. Cooling helps, but it can't stop the light-driven part. More on that in [Can better cooling let us keep full brightness?](#can-better-cooling-let-us-keep-full-brightness).

There is also no temperature sensor anywhere near the LED or the LCD. The driver has files called `ledtemp` and `lcdtemp`, and both read a constant 99 because nothing is connected. Nothing in the projector watches the polariser temperature, so nothing ever backs off. (See [cooling-and-fan.md](cooling-and-fan.md) for what the firmware does watch: only the fan speed.)

Our sources for the mechanism are a 2022 Strong Pilab article and a 2026 XBJ Projector article about LCD projector polarisers, plus polariser patents. The absorption figure is typical for this film type, not a measurement on our unit.

## Why the menu "Lamp" setting does not help

The vendor launcher has a "Lamp" (brightness) setting with four levels. It looks like exactly what we need. It is not.

What we found on our unit (July 2025 firmware, measured 2026-12-02):

- The Lamp setting writes `/sys/class/backlight/tv/brightness`, with values 50, 70, 90 and 100.
- That backlight device belongs to the **ge2d** display driver. It is a PWM backlight path that the mainline Linux project for this chip family showed is **not wired to the LED**. Their notes are blunt: PWM2 on pin PB4 does not dim the LED.
- We tested it directly: we set it from 100 to 50 and watched the image. **No visible dimming.** We set it back to 100.

What we have not done is measure wall power with the Lamp setting changed. A wattmeter test would be the final word. But with the mainline finding and our visual test pointing the same way, we stopped looking for a software path. The LED current is set by a trimmer on the LED driver board, and the firmware has no way to touch it.

In short: **the menu setting does not lower the LED current. Only the trimmer does.**

## The hole trick

The trick comes from 4PDA post #18 in the HY450 thread (13 Feb 2025). The author got it from a Telegram channel and documented it with photos. Several owners have since done it. The idea is simple: the trimmer that sets the LED current sits about 20 mm above the bottom of the case, right under a spot you can find with a ruler. Make a small hole there, reach in with a trimming tool, turn it down. No need to open the case.

### What you need

- A ruler or calipers and a marker.
- A soldering iron with an old tip you don't mind melting plastic with. Or a drill with a **depth stop** set to the case wall thickness.
- An **insulated** trimming tool (the plastic or ceramic kind sold for adjusting radio coils and trimmers). Not a metal screwdriver.
- A plug-in wattmeter (energy meter) for the wall socket. Strongly recommended: it is the only way to know how far you went.
- Patience. It is about 20 turns.

### Where to make the hole

1. Turn the projector **upside down** on a soft cloth.
2. Rotate it so that the **long side with the power socket faces you**, with the **socket at your right**.
3. Measure **80 mm from the left short edge** (the post's author ended up at 83 mm).
4. Measure **39 mm from the far long edge** (the edge away from you).
5. That point is near one of the rubber feet. Mark it.

<p align="center">
<img src="../assets/4pda18-2-measure-2.jpg" alt="Underside of an HY450, upside down, socket side toward the camera: a set square and a ruler mark the hole position about 80 mm from the left short edge and 39 mm from the far long edge" width="640">
</p>
<p align="center">
<img src="../assets/4pda18-1-measure-1.jpg" alt="Close-up of the rulers on the underside at the marked hole position" height="320">
<img src="../assets/4pda18-4-hole.jpg" alt="The finished hole in the bottom of the case" height="320">
<img src="../assets/4pda18-5-through-hole-trimmer.jpg" alt="View through the hole: the blue multi-turn trimmer next to the LED+ marking on the driver board" height="320">
</p>
<p align="center">
<img src="../assets/4pda18-3-underside.jpg" alt="Underside of the projector with the rubber feet and the power socket on the right" width="640">
</p>

*Top: measuring the spot. Middle: the rulers close up, the finished hole, and the view through it onto the blue
trimmer beside the "LED+" marking. Bottom: the underside, power socket on the right.*
*Photos: **Axxa**, 4PDA HY450 thread, [post #18](https://4pda.to/forum/index.php?showtopic=1102310&view=findpost&p=135353105)
(18.02.2025), used with permission.*

The measurements are from the left short edge and the far long edge, as described in post #18. We do not know the exact foot layout on every batch. Measure twice. If your unit looks different (different label, different feet), stop and compare with the photos above first.

### What is under the hole

About **20 mm** above the inside of the bottom panel sits the LED driver, which is part of the power supply board. On it:

- a **blue multi-turn trimmer**, the rectangular 3296 type with a small brass screw on top,
- printed next to an **"LED+"** marking on the board.

Teardown photos of our unit also show a blue multi-turn trimmer on the PSU/LED board, next to the transformer, which matches. A 3296-type trimmer is multi-turn: one full turn of the screw moves the wiper only a small part of its range, which is why you need about 20 turns. There is no hard stop at the end; a clutch lets it slip. So you cannot feel where the end is, and turning further does nothing harmful but also nothing useful.

### Step by step

1. **Unplug the projector from the wall.** Not standby. Unplugged. Wait a few minutes.
2. Mark the spot as above.
3. Make the hole, just wide enough for your trimming tool and a look inside (a few millimetres; the post gives no exact size):
   - **Soldering iron (what the post's author did):** melt through the plastic slowly. The advantage is that the tip stops when it is through; it does not grab and plunge into the board like a drill bit can.
   - **Drill:** set a depth stop to the wall thickness so the bit cannot go further than the plastic. Go slowly. Clear the swarf so no plastic chips fall onto the board.
4. Look in with a torch. You should see the blue trimmer with its screw, slightly off or straight above the hole. If you see nothing like it, do not poke around. Compare with the post photos.
5. With the projector still unplugged, put the insulated tool into the trimmer screw and turn **counter-clockwise** (as seen from below, through the hole) a few turns. Counter-clockwise lowers the current.
6. Plug in the wattmeter and the projector. Do not put anything into the hole while it is powered.
7. Start a bright, steady image (a white screen or a static menu) and note the wall power.
8. Unplug again, turn more, repeat until you reach the target.
9. Cover the hole with a piece of tape or a small sticker so dust doesn't get in.

The post's author worked with the unit running and watched the brightness live. That is faster, but it means a tool inside a box with mains voltage in it. Our advice: adjust with the projector unplugged, check with it running. It takes longer and you keep all your fingers.

### How far to turn it

| Setting | Wall power | Brightness | Source |
|---|---|---|---|
| Factory | not measured by us on the plain HY450 | 100 % | |
| Community target | about **72 W** at the wall | about **−30 %** | #92 (72 W), #70 (−30 %) |
| Gentler cut, with improved cooling | in between (an estimate) | about **−15 to −20 %** | our plan, see below |
| Another owner's choice | 120 W → 100 W | not stated | #134 |

Notes:

- Reaching ~72 W took **about 20 counter-clockwise turns** in post #18.
- For comparison, the brighter HY450C has been measured at about 111 W at the wall (a review figure). We have not measured our stock HY450 at the wall, so we can't give you a factory baseline. Measure yours before you start turning. That number is your reference.
- Image brightness falls roughly with LED current, and the eye is forgiving: a 30 % cut looks smaller than it sounds, especially in a dark room.
- Lower LED current also means less heat for the whole box, so the fan has an easier job. The fan speed itself is fixed (see [cooling-and-fan.md](cooling-and-fan.md)).

Owners who did this early report that spots never appeared (#70). We have not seen any report of the trick damaging a unit.

## Safety

The LED driver is on the **power supply board**, and that board is connected to the mains. The trimmer itself is on the low-voltage LED side, but you are working a few centimetres away from mains-voltage parts.

- Unplug before making the hole and before every adjustment.
- Use an insulated tool. Never a metal screwdriver.
- Never push a tool in further than needed to reach the trimmer screw.
- Don't let plastic swarf fall inside. Melting the hole avoids chips.
- Close the hole with tape afterwards.
- This voids whatever warranty you had. You probably guessed that.

If you are not comfortable with any of this, ask someone who is. The hole is small and permanent; mistakes inside the PSU are bigger and also permanent.

## Can better cooling let us keep full brightness?

Only partly. This is our reasoning, not a measured result, so treat the numbers as estimates.

- The internal blower pulls air in, past the LCD stack, and through the LED heatsink. The film's temperature is "air temperature plus a rise caused by the light it absorbs".
- More or cooler air reduces that rise. A 10 to 15 K cooler film could roughly halve the **thermal** part of the ageing.
- The **light-driven** part does not care about air. At full LED current the film still absorbs the same light.

So better cooling buys time, but it can't make full brightness safe. Our own plan combines both:

1. Improve airflow over the LCD stack, with a filtered intake and a sealed light path so dust doesn't come in with the extra air.
2. Keep a smaller cut, about **−15 to −20 %** instead of −30 %.
3. Log the glass temperature with a thermocouple taped to the edge of the heat glass, to see what the cooling actually does.
4. Keep a spare polariser glass in a drawer.

Nobody has published a long-term result for a fan mod on this projector family. Until somebody does, the −30 % trimmer setting is the safe default. The fan options and their limits are covered in [cooling-and-fan.md](cooling-and-fan.md).

## Already have spots? The replacement part

The damaged part is cheap and replaceable. Search for **"heat insulation glass with polarizer film"** together with your model name. For the HY300 the part is 72 × 35 mm and costs roughly $5 to $15. We have not measured the HY450 part; take it out and measure it before ordering.

Things to know:

- Replacing it means opening the case and reaching the optical stack. The panel flex latch is fragile (4PDA #19, #23: a folded piece of plastic film works as a shim if it breaks).
- Fit the new glass the same way round as the old one. The film side and the polarisation direction matter. A wrong orientation gives a dark or strangely coloured image.
- If the LCD panel itself is damaged, it is also sold separately: 4.5", 40-pin, part numbers **Z4451080 -V01 / -V06** and **Z4451080P -V09** (4PDA #97, #103).
- After the repair, turn the LED down before you use it, or you'll be buying the same part again in two months.
- Take photos at every step. When the fan and IR connectors were swapped by accident during a cleaning (4PDA #41 to #43), IR power-on and USB stopped working for good.

## Dust spots versus burn spots

The light path in these projectors is not sealed, so dust gets onto the LCD and the glass. Dust spots and burn spots look different:

| | Dust | Burn |
|---|---|---|
| Colour | dark grey or black | yellow or brown |
| Edge | sharp, small, sometimes hair-shaped | soft, blurry |
| Change over time | appear suddenly, can move | grow slowly, never move |
| Focus | sharpen or blur as you turn the focus (they sit on a different plane than the image) | follow the image plane |
| Fix | clean the panel and glass | replace the polariser glass, then turn the LED down |

Dust can be cleaned with a bulb blower once the stack is accessible. Never wipe the polariser film hard; it scratches easily. A filtered intake is the long-term answer.

## The HY450C and other variants

The trick above is for the plain **HY450**. On the **HY450C** the trimmer is somewhere else: one owner who drilled at the HY450 spot found only a shielding pad (#107). Another HY450C owner showed the internals (#142): there is still a trimmer and it still takes about 20 turns, it is just in a different place. Check photos for your exact model first. A hole in the wrong place is a hole for nothing.

The HY450C is brighter, louder and less dust-proof (#127), and its wall power is higher (~111 W), so it likely needs the trick even more. Some owners also report LEDs that died outright (#138 to #141, Aug 2026). Lower current helps the LED too.

## Software experiments that do not work (and one that crashes)

We looked hard for a software dimmer. For the record:

- **Menu "Lamp" setting:** writes the ge2d backlight. No visible effect on the LED (tested 2026-12-02).
- **`/sys/class/backlight/tv`:** the same path. Setting it from 100 to 50 changed nothing visible.
- **PWM2 on PB4:** shown by the mainline Linux project not to dim the LED.
- **`/sys/class/prj/bl_duty`:** forum posts say `echo N > /sys/class/prj/bl_duty` dims the LED on the HY350 Max. That is a different chip (H726). On our H713-family board, **reading or writing this file crashes and reboots the projector** (a NULL pointer in the vendor driver, and the kernel is set to panic on any oops). Never touch it.
- **`/sys/class/prj/speedlevel`:** changes the fan duty number, not the fan, and not the LED.

If you are experimenting with software on the device anyway, the usual safety rules apply: make a full eMMC backup first ([backup-and-recovery.md](backup-and-recovery.md)), never switch the A/B slot by hand, never run `fastboot oem lock`, never hand-edit the env partitions, and only flash images built for the board `h716m-tuna_p3`.

## FAQ

**Will I notice the darker picture?**
A little, in a lit room. In a dark room, much less than "30 %" suggests.

**Is the cut reversible?**
Yes. Turn the trimmer clockwise again. The hole stays, but tape covers it.

**Can I do it without a wattmeter?**
You can count turns (about 20 counter-clockwise for −30 % on the unit in post #18), but units differ. A wattmeter costs less than a polariser glass and takes the guessing out.

**My unit already has spots. Is it too late?**
For the existing spots, yes: they don't recover. Turning the LED down slows further damage. Replace the glass when it bothers you.

**Does a longer screensaver timeout or turning the picture off help?**
Yes, a little. Light that is not on does not age the film. The vendor's screen-off screensaver switches the LED and fan off together after 5 minutes of idle. Leave it enabled.

## Raw notes and sources

Our raw wiki notes (copied into this repo):

- [../docs/hardware.md](../docs/hardware.md): trimmer location, burn-spot cause, cooling plan, Lamp test.
- [../docs/community-4pda.md](../docs/community-4pda.md): digest of the 4PDA thread, brightness and burn-in section.
- [../docs/reverse-engineering.md](../docs/reverse-engineering.md): the `/sys/class/prj` files, `bl_duty` crash, screen-off screensaver.
- [../docs/log.md](../docs/log.md): dated entries for the Lamp test and the trimmer research.

Related guide pages:

- [cooling-and-fan.md](cooling-and-fan.md): the blower, cooling mods and their limits.
- [hardware.md](hardware.md): the rest of the hardware.

External:

- 4PDA, "Magcubic HY450 [Android]" thread, post #18 (13 Feb 2025, trimmer hole with photos), plus #66 to #70, #92, #97, #100, #103, #107, #127, #134, #138 to #142: https://4pda.to/forum/index.php?showtopic=1102310. Credit for the hole trick goes to the author of post #18 and the Telegram channel they cite.
- Mainline Linux for H713 projectors (well0nez/allwinner-h713-linux), which documents that PWM2/PB4 does not dim the LED: https://github.com/well0nez/allwinner-h713-linux
- Polariser ageing: Strong Pilab (2022) and XBJ Projector (2026) articles on LCD projector polarisers, plus polariser patents.
