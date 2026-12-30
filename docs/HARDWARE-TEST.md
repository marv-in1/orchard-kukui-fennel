# Hardware test report — v3 and v4 USB images

## v4 status

`kukui-omarchy-fennel-8g-v4.img` is built and statically verified, but has not
been boot-tested. It adds SSH over USB RNDIS and uses a peripheral-only Fennel
USB controller; it does not claim to fix audio or touchscreen support. See
`SSH-RECOVERY.md` for the PC and SSH setup.

## v3 image and reported results

### Image

- File: `kukui-omarchy-fennel-8g-v3.img`
- SHA-256: `91f45b4334b0e9e816b9c6810311fe6372fd3c1d2802c2e67313eb0c6eb1ece2`
- Board family: Fennel, MediaTek MT8183; exact SKU still to be identified on the device

### Reported results

| Function | Result |
|---|---|
| Keyboard | Works |
| Touchpad | Works |
| Audio | Still not working |
| Touchscreen | Still not working |
| Other functions | Reported as apparently working; a detailed feature matrix is still pending |

These are hardware observations, not static-image assertions. Audio and touchscreen remain open issues.

### Next diagnostics

Run on the device and attach the output:

```bash
echo '=== ALSA CARDS ==='; cat /proc/asound/cards; aplay -l; arecord -l
echo '=== AUDIO KERNEL LOG ==='; sudo dmesg | grep -iE 'snd|asoc|audio|da7219|rt1015|max98357|mt8183|codec|hdmi|error|fail' | tail -120
echo '=== TOUCHSCREEN / INPUT ==='; sudo libinput list-devices; sudo dmesg | grep -iE 'i2c|hid|touch|elan|elants|goodix|input' | tail -100
echo '=== MODULES ==='; lsmod | grep -E 'snd|elan|i2c_hid|hid_generic'
echo '=== JOURNAL ERRORS ==='; sudo journalctl -b -p err --no-pager | tail -80
```

The key questions are whether an ALSA card is created and which probe errors appear for the audio codec and the I²C touchscreen.
