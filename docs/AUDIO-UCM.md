# MT8183 DA7219 audio investigation

## Scope and status

This is a diagnostic report for the running Google Fennel SKU6 test system. It
does not claim a persistent fix for the remaining low-level headphone noise and
does not describe a new image. No proprietary firmware blob is included.

The sound card is `mt8183_da7219_rt1015p`, with card ID `mt8183da7219rt1`.
The DA7219 is the headset codec and RT1015P is the speaker amplifier/audio
component.

## ChromeOS reference

The original ChromeOS recovery image was inspected read-only. Its UCM v1 files
are stored in a board-specific directory:

```text
/usr/share/alsa/ucm/mt8183_da7219_rt1015p.fennel/
  HiFi.conf
  mt8183_da7219_rt1015p.fennel.conf
```

The official headphone route enables the digital playback and headphone switches,
the ST mixer routes, the DAC routes, and I2S3. Its mux values are:

```text
Out DAIL Mux = DAIL
Out DAIR Mux = DAIR
Out DACL Mux = DAIL
Out DACR Mux = DAIR
```

The internal microphone uses `hw:mt8183da7219rt1,5`, not capture device 6.

On Arch, the active configuration is UCM2 from `alsa-ucm-conf`, under:

```text
/usr/share/alsa/ucm2/MediaTek/mt8183/mt8183_da7219_rt1015p/
```

The UCM v1 files copied during diagnosis were removed from the running test
system. They were not added to the v10 image or to Git.

## Verified audio behavior

- Short direct-ALSA tones through `hw:0,0` and `plughw:0,0` were audible on both
  headphone channels in S16LE and S32LE without post-tone noise.
- The internal microphone recorded clear speech after selecting capture device
  5 and correcting the capture gain.
- Wired headphone output was audible, but an extended tone/silence sequence
  produced about one to two seconds of low-level crackling at the transition
  from tone to digital silence.
- The same extended sequence produced the noise with direct ALSA and PipeWire.
  It is therefore not a PipeWire-only or suspend-only problem.
- Disabling WirePlumber's automatic suspend, setting
  `api.alsa.disable-mmap=true`, and changing the PipeWire ALSA path to
  `plughw:0,0` did not remove the noise.
- Enabling `Headphone ZC Gain` did not produce a clearly confirmed improvement.
  The user considered the remaining low-level noise non-blocking during normal
  use.

## Running-system cleanup

The diagnostic state was restored as follows:

- `Headphone ZC Gain` is off.
- `Headphone` and `Playback Digital` playback switches are off (muted).
- Temporary WirePlumber diagnostic drop-ins were removed.
- The incorrectly copied flat UCM files and temporary test WAV files were removed.
- PipeWire, PipeWire-Pulse, and WirePlumber remained active, and SSH remained
  available.

The `91-kukui-capture-channels.conf` WirePlumber override and `mesa-utils` were
installed only on the running test system. They are not in the v10 image and
require review before inclusion in a future image.

## Remaining tests

- HDMI audio, separately from HDMI video.
- Wired headset buttons and complete headset-microphone behavior.
- A fresh boot and suspend/resume test after any persistent audio change.
- Investigation of the repeated `bt-agent.service` error for missing
  `/usr/bin/bt-agent`, although Bluetooth pairing and audio worked.

No v11 image was built as part of this diagnostic work.
