#!/system/bin/sh
# HY450 audio mixer defaults (hy450-unchained, 2026-12-07; wiki/audio.md).
#
# Run as root by init at boot and whenever one of the properties below changes. Cards are found
# by name, not number, because the number of the DSP card depends on module load order.
#
#   persist.vendor.audio.hy450.route          codec | bridge                       (codec)
#       codec : Android plays straight into the codec DAC (APB FIFO), as in build 1. HDMI-in
#               sound needs the DAC on I2S, which nothing switches in this route.
#       bridge: stock's architecture. The DAC listens to the audio DSP (I2S) for good; HDMI-in
#               and Android are mixed inside the DSP (graph 0x89), Android through the DSP card's
#               "bridge" PCM. Needs persist.vendor.audio.device=card:hy310hdmi,dac (patch 0051)
#               or, without 0051, persist.vendor.audio.pcm.card=<DSP card number>.
#   persist.vendor.audio.hy450.speaker_level  line-out level 0..31 (31 = 0 dB, 1.5 dB steps,
#               stock 26 = -7.5 dB); the loudest Android can get              (4)
#
# Falls back to the codec route when the DSP card is missing or not running.

log() { /system/bin/log -t hy450_audio "$*"; echo "hy450_audio: $*"; }

card_by_id() {  # $1 = ALSA card id
    for f in /proc/asound/card[0-9]*/id; do
        [ -r "$f" ] || continue
        if [ "$(cat "$f")" = "$1" ]; then
            n=${f#/proc/asound/card}; echo "${n%/id}"; return 0
        fi
    done
    return 1
}

card_by_name() {  # $1 = text in the long card name ("H713 Audio Codec")
    sed -n "s/^ *\([0-9][0-9]*\) \[.*\]: .*$1.*/\1/p" /proc/asound/cards | head -n 1
}

mix() {  # card, control, value(s)
    c=$1; shift; ctl=$1; shift
    if /system/bin/tinymix -D "$c" "$ctl" "$@" >/dev/null 2>&1; then
        log "card $c: $ctl = $*"
    else
        log "card $c: FAILED $ctl = $*"
    fi
}

route=$(getprop persist.vendor.audio.hy450.route)
[ -n "$route" ] || route=codec
level=$(getprop persist.vendor.audio.hy450.speaker_level)
case "$level" in ''|*[!0-9]*) level=4 ;; esac
[ "$level" -gt 31 ] && level=31

codec=$(card_by_name "H713 Audio Codec")
[ -n "$codec" ] || codec=0
dsp=$(card_by_id hy310hdmi)

if [ "$route" = bridge ]; then
    state=
    for s in /sys/bus/platform/drivers/sun50i-h713-msp/*/state; do
        [ -r "$s" ] && state=$(cat "$s")
    done
    if [ -z "$dsp" ] || [ "$state" != running ]; then
        log "bridge route asked for, but the DSP card is '${dsp:-absent}' in state '${state:-unknown}': using codec"
        route=codec
    fi
fi

# Analog side, the same for both routes: DAC digital 0 dB, line out (= the speaker amplifier's
# input) at the chosen level and on.
mix "$codec" "DAC Playback Volume" 63
mix "$codec" "Line Out Playback Volume" "$level"
mix "$codec" "Line Out Playback Switch" 1 1

if [ "$route" = bridge ]; then
    # The DSP's I2S output is clocked by the codec, parked at 48 kHz like the upstream h713-tv
    # does with the mixed graph; the bridge PCM is 48 kHz only.
    mix "$codec" "I2S Rate" 48000
    mix "$codec" "DAC Source" I2S
    mix "$dsp" "HDMI Playback Volume" 400      # 0 dB after the mixer (both inputs)
    mix "$dsp" "HDMI Mute Switch" 0            # master mute off
    mix "$dsp" "HDMI Input Mute Switch" 0      # HDMI branch live (silence without a source)
    mix "$dsp" "HDMI Audio Switch" 1           # HDMI receiver input on
else
    mix "$codec" "DAC Source" APB
    [ -n "$dsp" ] && mix "$dsp" "HDMI Audio Switch" 0
fi
setprop vendor.hy450.audio.route "$route"
log "route $route, speaker level $level, codec card $codec, DSP card ${dsp:-none}"
