# Spatial Entanglements – SuperCollider version

This folder is an open alternative to the Max patches. It is a port of `spatial-entanglements_interface.maxpat`, and it includes a random mode that stands in for `spatial-entanglements_random.maxpat`. It uses only SuperCollider's built-in objects, plus the optional Ambisonic Toolkit for decoding. You don't need any external that is Intel-only or hard to obtain.

## Requirements

- [SuperCollider](https://supercollider.github.io) 3.13 or later (macOS, Windows or Linux)
- Optional: the [Ambisonic Toolkit](https://www.ambisonictoolkit.net) (`atk-sc3` quark) for higher-order Ambisonics decoding to the dome. Without it, the patch uses its own built-in 3D amplitude panning.

To install the ATK, evaluate `Quarks.install("atk-sc3")` once in SuperCollider and recompile the class library.

## Run

1. Open `spatial-entanglements.scd` in the SuperCollider IDE.
2. Click inside the large `( … )` block and press **Cmd+Return** (Ctrl+Return on Windows and Linux).
3. The server boots, the sounds from `../snd` load, and a control window opens.

To stop everything, press **Stop** in the window or evaluate `~se.stopAll`.

## Signal flow

```
grains → harmonizer → ring modulator → filter → 8-channel space/reverb
       → auto-gain → interaction gate → 3D panning to the 12-speaker dome (+ sub)
```

This matches the Max patch: `p shredder` → `p Harmonizer` → `p Ringmodulator` → `p filter` → `p rev` → `p autogain` → `p interaction-gate` → `spat5.spat~` and the IEM decoder.

## Who controls what

| Tense-gritter | OSC port | Controls |
|---|---|---|
| A | 44442 | **grains:** flex 1+2 = pitch (×0.7–1.4); quaternion x = position in the sound, y = grain length (100–2000 ms), z = grain rate (8–256 ms) and volume |
| B | 44443 | **timbre:** quaternion w/x/y/z = levels of the 4 harmonizer voices; flex 1+2 = filter frequency |
| C | 44444 | **space:** orientation (quaternion → yaw/pitch) = azimuth and elevation of the 8 sources |

The filter Q (1) and the ring-mod mix (76/127) stay fixed unless Wekinator controls them, as in the Max patch.

Each interface sends `/esp/flexValue1…3`, `/esp/stretchValue3|4`, `/esp/accel`, `/esp/gyro` and `/esp/quat`, the same as for the Max patch.

**Motion features.** The script works these out from the auto-scaled accelerometer and gyro data, as `p iosca-analyse` does in Max:

- a **kick** from A loads a random sound file
- a **kick** from B picks a random harmonizer preset
- A held **still** freezes the reverb

**Interaction gate.** The sound fades in when at least 2 players move at the same time (gyro magnitude ≥ 0.3, with a 1.5 s hold). Use **Bypass gate** for soundcheck.

**Wekinator.** The 9 flex and stretch values are sent to `127.0.0.1:6448` as `/wek/inputs`, in the same order as the Max patch. Outputs arriving on port 12000 (`/wek/outputs`, range 0–1) are mapped as in Max: output 1 → grain pitch, 2 → filter Q, 3 → ring-mod mix. Outputs 4–9 are free; they are stored in `~se.weki`, and you can map them in `~se.onWeki`.

## Settings

Everything you might want to change is in `se.cfg` at the top of the script:

- sensor ports and the Wekinator address
- speaker directions and the sub output
- the panner: `\auto`, `\atk` or `\direct`
- master gain
- parameter ranges
- gate threshold, hold time and number of players
- motion-feature thresholds
- harmonizer presets

**Speaker layout.** The 12 speakers sit on the vertices of an icosahedron standing on one face: rings of three at −52.6°, −10.8°, +10.8° and +52.6° elevation, with the subwoofer on output 13. The main README has the full table.

**Test speakers** in the window sends a short noise burst to each speaker in turn, then to the sub. Use it to check that the channel order and the left/right orientation match your dome.

## Differences from the Max version

| Max | SuperCollider |
|---|---|
| `g.tfog~` (Gerhard Eckel's FOG grains) | `GrainBuf` with the same envelope shape (25 % in, 50 % hold, 25 % out) |
| `harm-gran2~` harmonizer | `PitchShift` |
| `spat5.cascade~` filter | `RLPF` / `RHPF` / `BPF` / `BRF` / `BPeakEQ` |
| Spat reverb + MNSpectralDroneMaker | 8-line feedback delay network, with freeze |
| Spat HOA 3rd order + IEM SimpleDecoder, MultiEQ, OmniCompressor | ATK HOA (2nd order by default) or direct panning, plus a limiter |
| R-IoT `intensity` / `kick` / `still` | simplified versions of the same three features |

Spat's perceptual parameters (presence, warmth, brilliance), which C's flex sensors control in Max, aren't ported.

The script has been run with SuperCollider 3.13 using a dummy audio driver. A test with simulated sensor data checked the gate behaviour (one player stays silent, two players open it), the signal levels through every stage, the kicks and random mode. It has **not** been tested on the dome itself, and the ATK path hasn't been tested yet. Please check the speaker order and the levels on site.
