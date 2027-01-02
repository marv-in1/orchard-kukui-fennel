# v10 hardware test checklist

Image: `kukui-omarchy-fennel-8g-v10.img`
Board: Google Fennel SKU6, MediaTek MT8183 (aarch64)

## Included in this image

- The v9 brightness, audio, German-layout, NetworkManager/SSH, and SKU6
  touchscreen configuration.
- `keyd` with the Fennel SKU6 internal `cros_ec` keyboard mapping.
- `upower` and its dependencies for the Omarchy battery indicator.
- `bluez` and `bluez-utils`, with the Bluetooth system service enabled.

These are image contents, not a claim that every function has passed a fresh
hardware boot test.

## After flashing and booting

Run these read-only checks in a terminal on the Chromebook (use the `alarm`
session for `hyprctl` and `pactl`):

```bash
cat /proc/device-tree/model
systemctl is-active keyd upower bluetooth NetworkManager sshd
keyd check
libinput list-devices
upower -e
omarchy-battery-status
bluetoothctl list
bluetoothctl show
hyprctl monitors
for s in /sys/class/drm/card*-*/status; do
    [ ! -e "$s" ] || echo "$s=$(cat "$s")"
done
ls -l /dev/dri
pactl list short sinks
pactl list short sources
dmesg | grep -iE 'panfrost|mali|gpu|hdmi|displayport|da7219|rt1015|bluetooth|hci' | tail -100
```

## Functional tests

| Area | Test | Expected evidence |
|---|---|---|
| Boot | Cold boot from the USB stick | Desktop reaches login without the `rootpart` emergency shell |
| Keyboard | Upper row, Launcher+F1-F10, media keys, F4/F5 | Correct Chromebook functions and real function keys with Launcher |
| Wi-Fi / SSH | Connect to a network and log in over SSH | Address assigned and SSH succeeds |
| Touchpad / touchscreen | Pointer, gestures, touch input | Both input devices respond independently |
| Battery | Observe the Omarchy bar while charging/discharging | Percentage/icon and charging state update |
| Speakers | Play a sound after a cold boot | Audible playback |
| Microphone | Record a short sample | Capture source is available and records audio |
| Headphones | Connect a jack headset | Headphone route is selectable and audible |
| Bluetooth | Pair a phone or headphones | Controller is listed and a device connects; test audio if supported |
| HDMI / DisplayPort | Connect an external monitor and, if available, HDMI audio | External monitor appears in `hyprctl monitors`; audio route is tested separately |
| GPU | Run `eglinfo`/`glxinfo` or a small graphics test if available | Renderer and driver are identified; otherwise record CPU fallback |
| Suspend / resume | Suspend and wake the laptop | Wake succeeds and audio/input/battery remain usable |
| Lid / cover | Close and reopen the lid where supported | Lid state is detected and the session behaves as expected |

Record the exact board model, kernel version, and any failing command output.
Do not treat an idle/suspended PipeWire sink alone as an audio failure.

## Running-system audio findings (not image contents)

The running v10 test system was used to compare the official ChromeOS UCM/CRAS
reference with the Arch ALSA configuration. Short direct-ALSA tones through
`hw:0,0` and `plughw:0,0`, in both S16LE and S32LE, were audible on both
headphone channels without post-tone noise. An extended tone/silence sequence
produced about one to two seconds of low-level crackling at the transition from
tone to digital silence with both direct ALSA and PipeWire. Therefore this is
not a PipeWire-only or suspend-only issue. Disabling WirePlumber's automatic
suspend, disabling ALSA mmap, and changing the PipeWire path to `plughw` did
not remove it. Enabling headphone zero-crossing did not produce a clearly
confirmed improvement; the user considered the remaining low-level noise
non-blocking during normal use.

No persistent fix for this low-level silence noise is claimed. The running
system was returned to muted outputs with zero-crossing disabled, and the
temporary UCM copies and diagnostic PipeWire drop-ins were removed. HDMI audio,
headset buttons, and a fresh-boot test of any future audio change remain
separate tests. Do not start v11 solely on the basis of these diagnostic tests.
