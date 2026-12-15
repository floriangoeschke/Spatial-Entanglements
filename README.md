# Spatial Entanglements

**A relational musical instrument for collaborative spatial sound.**

*Spatial Entanglements* is a performative installation meant for audiences to interact with spatial sound. It is made of a mobile 12.1-channel full-sphere Ambisonics dome and three tangible interfaces (Tense-gritters). The dome is a lightweight, self-carrying tensegrity structure. The hand-held interfaces are based on the same structural principle. Each interface is equipped with a motion sensor at its centre and flex sensors at each of the handles. An ESP32 sends data to Max/MSP over WiFi using OSC. The motion sensors as well as the flex sensors inside the interfaces control the parameters of a granular synthesis engine.[^1][^2] The sensor data is analysed with Wekinator and mapped to both sound processing and to spatialization using IRCAM's Spat library.

The design builds on ideas from serial composition, where the spatial movement of sound is treated as one musical parameter alongside pitch, duration, intensity and timbre.[^3] These parameters are split across the interfaces, and each interface controls combinations of them. All musical parameters can only be changed when at least two players interact, asking participants to temporarily form a *spatial audio ensemble*.

By **Florian Goeschke**, Tangible Music Lab, University of Arts Linz, 2024. Video: <https://vimeo.com/838339681> · Project page: [Behance](https://www.behance.net/gallery/173587209/SPATIAL-ENTANGLEMENTS)

![Spatial Entanglements at Ars Electronica 2024](https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/255b1d173587209.6766992f92751.jpg)
<sub>Spatial Entanglements at Ars Electronica 2024 © Bogi Nagy</sub>

```
 Tense-gritter A ──┐                                      ┌── Wekinator (optional)
 Tense-gritter B ──┼── WiFi / OSC ──▶ Computer: Max patch ┤    /wek/inputs ▶ 6448, /wek/outputs ◀ 12000
 Tense-gritter C ──┘   ports 44442,      (or SuperCollider)│
 ESP32: motion sensor  44443, 44444                        └── sound card, 13 outputs ──▶ 12 speakers on an
 + flex sensors                                                                           icosahedron + subwoofer
```

## Start

1. **Install Max and the libraries once.** Max 8.3 or later, plus the libraries listed under [Requirements](#requirements). The IEM Plug-in Suite does the decoding to the dome.
2. **Get the files.**
   ```
   git clone https://github.com/floriangoeschke/Spatial-Entanglements.git
   cd Spatial-Entanglements
   claude
   ```
   The last command opens [Claude Code](https://claude.com/claude-code) in the project folder, where you can explore the patches or adapt them. It's optional.
3. **Put the folder where the patch looks for its sounds:** `~/MAX 8/max-projects/spatial-entanglements/`. If you keep it somewhere else, click **open soundfolder** in the patch and choose `snd/`.
4. **Connect the dome.** Speakers 1–12 and the subwoofer go to outputs 1–13 of the sound card, as shown under [Space](#space).
5. **Switch on the three Tense-gritters.** They send to this computer on ports 44442 (A), 44443 (B) and 44444 (C).
6. **Open `spatial-entanglements_interface.maxpat` and turn on audio.** For a soundcheck, open `p interaction-gate` and tick **Bypass**. Untick it before the audience comes in.
7. **Optional: start Wekinator** with 9 inputs and 9 outputs (see [Wekinator](#wekinator)).

No interfaces at hand? Open **`spatial-entanglements_random.maxpat`**, which plays by itself, or use the random mode of the [SuperCollider version](sc/README.md).

## What you hear

The sound is **silent until at least two players move at the same time**. Grains from one of the five sounds in `snd/` pass through a harmonizer, a ring modulator, a filter and a spatial reverb with eight channels. The result becomes eight sources moving around the dome. Each Tense-gritter controls its own group of parameters:

| Tense-gritter | Controls |
|---|---|
| **A** (port 44442) | **grains:** flex 1+2 = pitch (×0.7–1.4); motion: quaternion x = position in the sound, y = grain length (100–2000 ms), z = grain rate (8–256 ms) and volume. A **kick** loads another sound file; holding A **still** freezes the reverb. |
| **B** (port 44443) | **timbre:** quaternion w/x/y/z = levels of the four harmonizer voices; flex 1+2 = filter frequency. A **kick** picks another harmonizer chord. |
| **C** (port 44444) | **space:** orientation = azimuth and elevation of the eight sources; flex 2+3 = Spat's presence, warmth and brilliance. |

`se.autoscale` calibrates each motion value to the range it actually reaches. The **reset** button next to `p data_mapping` starts the calibration again. The motion features *kick* and *still* come from IRCAM's R-IoT analysis (`intensity`, `kick`, `still`).

**Interaction gate.** `p interaction-gate` sits between the eight sources and `spat5.spat~`:

- A Tense-gritter counts as **active** while its gyro magnitude is above a threshold (default 0.3). It stays active for 1.5 s after it stops moving.
- The sound fades in (300 ms) when at least **2 players** are active, and fades out (2 s) when fewer are.
- Inside the subpatch you can set the threshold, the hold time and the number of players needed, and see who is active.

Set the threshold on site so that an interface lying still reads as inactive and a gentle movement reads as active.

## Space

The dome is a mobile 12.1 system. It has 12 speakers on the vertices of an **icosahedron** standing on one of its triangular faces, plus one subwoofer. The vertices form four rings of three speakers, with each ring rotated 60° against the one below:

| Output | Ring | Azimuth | Elevation |
|---|---|---|---|
| 1, 2, 3 | bottom | 240°, 0°, 120° | −52.6° |
| 4, 5, 6 | lower middle | 180°, 300°, 60° | −10.8° |
| 7, 8, 9 | upper middle | 240°, 0°, 120° | +10.8° |
| 10, 11, 12 | top | 180°, 300°, 60° | +52.6° |
| 13 | subwoofer | – | – |

Azimuth is measured clockwise from the front (0°), as in Spat. Spat encodes the eight sources as 3rd-order Ambisonics. The SimpleDecoder from the [IEM Plug-in Suite](https://plugins.iem.at) decodes them to the 12 speakers and the subwoofer, then MultiEQ and OmniCompressor follow. The speaker list in `p sources+speakers` rounds the elevations to ±22.5° and ±67.5°. That makes no difference there, because Spat doesn't decode. The SuperCollider version uses the exact icosahedron angles.

## Wekinator

The interface patch exchanges data with [Wekinator](http://www.wekinator.org) over OSC. The code for this is in `p iOSCa` → `p WEKI`.

| Direction | Address | Port | Data |
|---|---|---|---|
| Max → Wekinator | `/wek/inputs` | `127.0.0.1:6448` | 9 values, sent at most every 33 ms: A flex 1, flex 2; B flex 1, flex 2, stretch; C flex 1, flex 2, flex 3, stretch |
| Wekinator → Max | `/wek/outputs` | `12000` | 9 values (0–1), sent on to `str-1` … `str-9` |

Set Wekinator to 9 inputs and 9 outputs, each output in the range 0–1. Use the `/wekinator/control/setInputNames` message in `p "Weki settings"` to name the inputs (`slider1` … `slider9`). These outputs are connected to sound parameters:

| Output | Receiver | Controls |
|---|---|---|
| 1 | `r str-1` in `p pitch` | grain pitch (transposition ×0.7–1.4) |
| 2 | `r str-2` in `p filter` | filter Q (1–10) |
| 3 | `r str-3` on the main level | ring-mod mix |
| 4–9 | `str-4` … `str-9` | free for your own mappings |

The sensors also drive the sound directly, so the patch plays without Wekinator running. The random patch does not use Wekinator.

## Two ways to run

| | **Max** (the installation as shown) | **SuperCollider** (open alternative) |
|---|---|---|
| Start | `spatial-entanglements_interface.maxpat` | `sc/spatial-entanglements.scd` (Cmd+Return) |
| Needs | Max 8.3+, Spat 5, IEM plug-ins and further libraries (see below) | SuperCollider 3.13+; the Ambisonic Toolkit is optional |
| Grains | `g.tfog~` (Gerhard Eckel) | `GrainBuf` |
| Space | Spat HOA + IEM SimpleDecoder | ATK HOA, or built-in 3D panning |
| Runs on | macOS; some externals need Rosetta on Apple Silicon | macOS, Windows, Linux, natively |
| Without players | `spatial-entanglements_random.maxpat` | **Random mode** in the window |

Both use the same OSC ports, the same parameter mapping, the same interaction gate and the same Wekinator ports. See [sc/README.md](sc/README.md) for the SuperCollider version.

## If something stops

- **"No such object" in the Max Console:** Max isn't seeing the folder where a library is installed. Add that folder (with subfolders) under **Options → File Preferences**.
- **"incorrect architecture" or "couldn't be loaded":** the external is Intel-only. Quit Max, select the Max app in Finder, choose **Get Info**, tick **Open using Rosetta**, and start Max again.
- **"patchcord … out of range: deleting patchcord":** this follows from a missing object. Don't save the patch in that state, or the cords are lost. Fix the missing library first.
- **`buffer~: … can't open`:** the sounds aren't where the patch looks for them. Move the folder (step 3), or click **open soundfolder**.
- **No sound although players move:** check the gate in `p interaction-gate`. Are two players shown as active? If not, lower the threshold or tick Bypass to test the rest of the chain.
- **Strange motion mapping after moving the interfaces to another room:** press the **reset** button next to `p data_mapping` to recalibrate.

## Requirements

- Max 8.3 or later. The patches were made in Max 8, and Max 9 also opens them. On Apple Silicon Macs, if an external such as `g.tfog~` does not load, start Max in Rosetta (Intel) mode.
- The Tense-gritter interfaces (ESP32, OSC over WiFi) for live play. Wekinator is optional.
- An Ambisonics speaker setup, or binaural monitoring.

### Included in this repository

| File | Source |
|---|---|
| `se.autoscale.maxpat` | tracks the range of each sensor value and rescales it to 0–1 (made for this project) |
| `harm-gran2~.maxpat` | from the CNMAT Max externals, © UC Regents, see `licenses/CNMAT.txt` |

Keep them in the same folder as the patches so Max finds them.

### Install separately

| Objects used | Library | Get it from |
|---|---|---|
| `spat5.*` | IRCAM Spat 5 | [IRCAM Forum](https://forum.ircam.fr/projects/detail/spat/) |
| `vst~` after `spat5.spat~` | IEM Plug-in Suite: SimpleDecoder (3rd-order Ambisonics → 12 speakers + sub), MultiEQ, OmniCompressor | [plugins.iem.at](https://plugins.iem.at) (free, open source) |
| `lb`, `trans`, `random-ramp`, `serial-rhythm`, … | [RTC-lib](https://essl.at/works/rtc.html) by Karlheinz Essl | Max Package Manager |
| `riotbitalino`, `intensity`, `kick`, `still` | IRCAM BITalino R-IoT library | [motion-analysis-max](https://github.com/Ircam-R-IoT/motion-analysis-max) (`extras/max-bitalino-riot`) |
| `pipo` (inside `intensity` and `kick`) | IRCAM MuBu | Max Package Manager |
| `OSC-route` (inside `harm-gran2~`) | CNMAT externals | [CNMAT-Externs](https://github.com/CNMAT/CNMAT-Externs) |
| `g.tfog~` | granular external by Gerhard Eckel[^1] | not publicly available; ask Gerhard Eckel (IEM Graz) |
| `stpan1~` | MSP-Jimmies (IRCAM) | MSP-Jimmies 1.1 |
| `crossfade~` | OMax 4 (IRCAM) | [OMax](https://github.com/DYCI2/OMax4) |
| `between` | Samplor | Samplor package |
| `vst~` in `p rev` | MNSpectralDroneMaker plug-in (Audio Unit) | plug-in vendor |

## Files

```
spatial-entanglements_interface.maxpat   main patch: Tense-gritter input, sound processing, spatialization
spatial-entanglements_random.maxpat      autonomous version with randomised control
se.autoscale.maxpat, harm-gran2~.maxpat  helper abstractions used by the patches
snd/                                     source sounds (bees, drainpipe, flageolet, wood, wood-1)
sc/                                      SuperCollider version (see sc/README.md)
licenses/                                licences of included third-party files
```

This repository was compiled with the help of Claude (Anthropic). Claude helped prepare the patches, add the interaction gate, port the installation to SuperCollider and write this README.

## Gallery

<p align="center">
<img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/bd9cfc173587209.67681b5f2ad0b.jpg" width="49.90%"><img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/9a0f83173587209.6496d6a5b4783.jpg" width="49.90%"><br>
<img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/e1e098173587209.659f017d2b96c.jpg" width="34.10%"><img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/ab9963173587209.6661a5f8c613e.jpeg" width="31.61%"><img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/3ea172173587209.6766992eee376.jpeg" width="34.10%">
</p>
<sub>Spatial Entanglements at SMC 2023 Stockholm © Major Design (G. Fazekas)</sub>

## License

Spatial Entanglements © Florian Goeschke. The patches, the SuperCollider code, the sounds and this documentation are licensed under [Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International (CC BY-NC-SA 4.0)](https://creativecommons.org/licenses/by-nc-sa/4.0/); the full text is in [`LICENSE`](LICENSE). You may share and adapt the work for non-commercial purposes if you credit the author and release your adaptations under the same licence.

Exceptions: `harm-gran2~.maxpat` comes from the CNMAT Max externals and is under CNMAT's licence (see [`licenses/CNMAT.txt`](licenses/CNMAT.txt)). The photos belong to their photographers. The third-party libraries listed under Requirements are not part of this repository and keep their own licences.

## References

[^1]: G. Eckel, M. Rocha Iturbide, B. Becker, "The Development of GiST, a Granular Synthesis Toolkit Based on an Extension of the FOF Generator", *Proceedings of the ICMC*, Banff, 1995. Both patches use Eckel's `g.tfog~` external as their grain engine.

[^2]: K. Essl, *RTC-lib – Real Time Composition Library*, https://essl.at/works/rtc.html

[^3]: K. Stockhausen, "Musik im Raum" (1958). In: *Texte zur Musik*, Vol. 1, DuMont, Cologne, 1963.

- E. Tomás, F. Goeschke, M. Kaltenbrunner, "Exploring Design Patterns for Spatial Instruments: User-Driven Strategies, Spatialized Synthesis and Loudspeaker Topologies", NIME 2024. https://nime.org/proceedings/2024/nime2024_19.pdf
- F. Goeschke, "The SonIcosahedron – a spatial (auto)instrument", NIME 2021. https://doi.org/10.21428/92fbeb44.7dca3414
