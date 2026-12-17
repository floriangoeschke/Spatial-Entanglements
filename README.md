# Spatial Entanglements

**A relational musical instrument for collaborative spatial sound.**

![Spatial Entanglements at Ars Electronica 2024](https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/255b1d173587209.6766992f92751.jpg)
<sub>Spatial Entanglements at Ars Electronica 2024 © Bogi Nagy</sub>

*Spatial Entanglements* is a performative installation meant for audiences to interact with spatial sound. It is made of a mobile 12.1-channel full-sphere Ambisonics dome and three tangible interfaces (Tense-gritters). The dome is a lightweight, self-carrying tensegrity structure. The hand-held interfaces are based on the same structural principle. Each interface is eqiuipped with a motion sensor at its centre and flex sensors at each of the handles. An Esp32 sends data to Max/MSP over WiFi using OSC. The motion sensors as well as the flex sensors inside the interfaces control the parameters of a granular synthesis engine.[^1][^2] The sensor data is analysed with Wekinator and mapped to both sound processing and to spatialization using IRCAM's Spat library.

The design builds on ideas from serial composition, where the spatial movement of sound is treated as one musical parameter alongside pitch, duration, intensity and timbre.[^3] These parameters are split across the interfaces, and each interface controls combinations of them. All musical parameters can only be changed when at least two players interact, asking participants to temporarily form a *spatial audio ensemble*.

How the project developed, from the iOSCahedron through everyday objects for each serial parameter to the tensegrity prototypes: [docs/RESEARCH.md](docs/RESEARCH.md).

Florian Goeschke, Tangible Music Lab, University of Arts Linz 2024

## Contents

```
spatial-entanglements_interface.maxpat   main patch: Tense-gritter input, sound processing, spatialization
spatial-entanglements_random.maxpat      autonomous version with randomised control
snd/                                     source sounds (bees, drainpipe, flageolet, wood, wood-1)
se.autoscale.maxpat, harm-gran2~.maxpat    helper abstractions used by the patches
sc/                                        SuperCollider version (open alternative, see sc/README.md)
arduino/                                   firmware for the three Tense-gritters (ESP32, see arduino/README.md)
docs/RESEARCH.md                           the research process: serial parameters, objects, tensegrity prototypes
```

## Getting started

```
git clone https://github.com/floriangoeschke/Spatial-Entanglements.git
cd Spatial-Entanglements
claude
```

The last command opens [Claude Code](https://claude.com/claude-code) in the project folder. You can use it to explore the patches or adapt them.

This repository was compiled with the help of Claude (Anthropic). Claude helped prepare the patches, add the interaction gate and write this README.

Open either patch in Max (8.3 or later). The sound-file menu reads from `~/MAX 8/max-projects/spatial-entanglements/snd/`. If you clone the repo somewhere else, use **open soundfolder** in the patch to choose `snd/`.

## Speaker layout

The dome is a mobile 12.1 system. It has 12 speakers on the vertices of an **icosahedron** standing on one of its triangular faces, plus one subwoofer. The vertices form four rings of three speakers, with each ring rotated 60° against the one below:

| Output | Ring | Azimuth | Elevation |
|---|---|---|---|
| 1, 2, 3 | bottom | 240°, 0°, 120° | −52.6° |
| 4, 5, 6 | lower middle | 180°, 300°, 60° | −10.8° |
| 7, 8, 9 | upper middle | 240°, 0°, 120° | +10.8° |
| 10, 11, 12 | top | 180°, 300°, 60° | +52.6° |
| 13 | subwoofer | – | – |

Azimuth is measured clockwise from the front (0°), as in Spat. In the Max patch, Spat encodes 3rd-order Ambisonics, and the SimpleDecoder from the [IEM Plug-in Suite](https://plugins.iem.at) decodes it to these 12 outputs and the subwoofer on output 13. The speaker list in `p sources+speakers` rounds the elevations to ±22.5° and ±67.5°. That makes no difference there, because Spat doesn't decode. The SuperCollider version uses the exact icosahedron angles.

## SuperCollider version

The `sc/` folder contains a SuperCollider port of the installation. It is published next to the Max patches as an open alternative. It needs no third-party externals: only SuperCollider itself, plus the optional Ambisonic Toolkit for decoding. It runs natively on Apple Silicon, Windows and Linux. It uses the same OSC ports and the same mapping of parameters to the three Tense-gritters, and it has the same interaction gate and a random mode. See [sc/README.md](sc/README.md).

## Interaction gate

The interface patch stays silent until enough players move at the same time. This is done by `p interaction-gate`, which sits between the eight source channels and `spat5.spat~`.

- A Tense-gritter counts as **active** while its gyro magnitude (`gyro-2/3/4-xyz`) is above the threshold. It stays active for the hold time after it stops moving.
- The sound fades in (300 ms) when at least **2 players** are active, and fades out (2 s) when fewer are.
- You can set the threshold (default 0.3), the hold time (default 1500 ms) and the number of players needed (1–3) inside the subpatch. It also shows which players are active. **Bypass** keeps the gate open for setup and soundcheck.

Set the threshold on site so that an interface lying still reads as inactive and a gentle movement reads as active.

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

## Requirements

- Max 8.3 or later. The patches were made in Max 8, and Max 9 also opens them. On Apple Silicon Macs, if an external such as `g.tfog~` does not load, start Max in Rosetta (Intel) mode.
- Wekinator, plus the Tense-gritter interfaces (ESP32, OSC over WiFi), for live play
- An Ambisonics speaker setup, or binaural monitoring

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
| `lb`, `trans`, `random-ramp`, `serial-rhythm`, … | [RTC-lib](https://essl.at/works/rtc.html) by Karlheinz Essl | Max Package Manager |
| `riotbitalino`, `intensity`, `kick`, `still` | IRCAM BITalino R-IoT library | [motion-analysis-max](https://github.com/Ircam-R-IoT/motion-analysis-max) (`extras/max-bitalino-riot`) |
| `pipo` (inside `intensity` and `kick`) | IRCAM MuBu | Max Package Manager |
| `OSC-route` (inside `harm-gran2~`) | CNMAT externals | [CNMAT-Externs](https://github.com/CNMAT/CNMAT-Externs) |
| `g.tfog~` | granular external by Gerhard Eckel[^1] | not publicly available; ask Gerhard Eckel (IEM Graz) |
| `stpan1~` | MSP-Jimmies (IRCAM) | MSP-Jimmies 1.1 |
| `crossfade~` | OMax 4 (IRCAM) | [OMax](https://github.com/DYCI2/OMax4) |
| `between` | Samplor | Samplor package |
| `vst~` after `spat5.spat~` | IEM Plug-in Suite: SimpleDecoder (3rd-order Ambisonics → 12 speakers + sub), MultiEQ, OmniCompressor | [plugins.iem.at](https://plugins.iem.at) (free, open source) |
| `vst~` in `p rev` | MNSpectralDroneMaker plug-in (Audio Unit) | plug-in vendor |

If the Max Console shows "No such object", Max isn't seeing the folder where these libraries are installed. Add that folder (with subfolders) under **Options → File Preferences**. If it shows "incorrect architecture" or "couldn't be loaded", the external is Intel-only: start Max in Rosetta mode (Finder → Max app → Get Info → Open using Rosetta).

## Gallery

<p align="center">
<img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/bd9cfc173587209.67681b5f2ad0b.jpg" width="49.90%"><img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/9a0f83173587209.6496d6a5b4783.jpg" width="49.90%"><br>
<img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/e1e098173587209.659f017d2b96c.jpg" width="34.10%"><img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/ab9963173587209.6661a5f8c613e.jpeg" width="31.61%"><img src="https://mir-s3-cdn-cf.behance.net/project_modules/max_1200/3ea172173587209.6766992eee376.jpeg" width="34.10%">
</p>
<sub>Spatial Entanglements at SMC 2023 Stockholm © Major Design (G. Fazekas)</sub>

Video: https://vimeo.com/838339681 · Project page: [Behance](https://www.behance.net/gallery/173587209/SPATIAL-ENTANGLEMENTS)

## License

Spatial Entanglements © Florian Goeschke. The patches, the SuperCollider code, the sounds and this documentation are licensed under [Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International (CC BY-NC-SA 4.0)](https://creativecommons.org/licenses/by-nc-sa/4.0/); the full text is in [`LICENSE`](LICENSE). You may share and adapt the work for non-commercial purposes if you credit the author and release your adaptations under the same licence.

Exceptions: `harm-gran2~.maxpat` comes from the CNMAT Max externals and is under CNMAT's licence (see [`licenses/CNMAT.txt`](licenses/CNMAT.txt)). The photos in the Gallery belong to their photographers. The third-party libraries listed under Requirements are not part of this repository and keep their own licences.

## References

[^1]: G. Eckel, M. Rocha Iturbide, B. Becker, "The Development of GiST, a Granular Synthesis Toolkit Based on an Extension of the FOF Generator", *Proceedings of the ICMC*, Banff, 1995. Both patches use Eckel's `g.tfog~` external as their grain engine.

[^2]: K. Essl, *RTC-lib – Real Time Composition Library*, https://essl.at/works/rtc.html

[^3]: K. Stockhausen, "Musik im Raum" (1958). In: *Texte zur Musik*, Vol. 1, DuMont, Cologne, 1963.

- E. Tomás, F. Goeschke, M. Kaltenbrunner, "Exploring Design Patterns for Spatial Instruments: User-Driven Strategies, Spatialized Synthesis and Loudspeaker Topologies", NIME 2024. https://nime.org/proceedings/2024/nime2024_19.pdf
- F. Goeschke, "The SonIcosahedron – a spatial (auto)instrument", NIME 2021. https://doi.org/10.21428/92fbeb44.7dca3414
