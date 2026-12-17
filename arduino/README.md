# Tense-gritter firmware

One sketch per interface. Each ESP32 reads a BNO055 motion sensor (I²C) and
up to four flex/stretch sensors, smooths the flex readings (exponential moving average,
α = 0.1), scales each one to 0–1, and sends everything as OSC over WiFi to
the computer running Max.

| Interface | Sketch | Board | Flex pins | UDP port |
|---|---|---|---|---|
| A | `tense-gritter-A/` | SparkFun ESP32 Thing Plus | 39, 36, 32, 33 | 44442 |
| B | `tense-gritter-B/` | ESP32-S2 | 9, 7, 6, 10 | 44443 |
| C | `tense-gritter-C/` | ESP32-S2 | 9, 7, 6, 10 | 44444 |

The ports are the ones `spatial-entanglements_interface.maxpat` listens on
(`p iOSCa`).

## OSC messages

Each interface sends what `p iOSCa` in the Max patch routes on its port:

| Interface | Sensor values (one float each, 0–1) |
|---|---|
| A | `/esp/flexValue1`, `/esp/flexValue2` |
| B | `/esp/flexValue1`, `/esp/flexValue2`, `/esp/stretchValue3` |
| C | `/esp/flexValue1`, `/esp/flexValue2`, `/esp/flexValue3`, `/esp/stretchValue4` |

All three also send:

| Address | Values |
|---|---|
| `/esp/orientation` | Euler angles x, y, z |
| `/esp/accel` | acceleration x, y, z |
| `/esp/gyro` | rotation speed x, y, z |
| `/esp/quat` | quaternion w, x, y, z |

## Setup

1. Arduino IDE with the ESP32 boards package.
2. Libraries: **OSC** (CNMAT), **Ewma**, **Adafruit BNO055**, **Adafruit
   Unified Sensor**.
3. In each sketch folder, copy `secrets.example.h` to `secrets.h` and enter
   the WiFi network name and password. `secrets.h` stays out of git.
4. Set `udpAddress` in the sketch to the IP address of the computer running
   Max (now `192.168.0.101`).
5. Upload: interface A to the Thing Plus, B and C to the ESP32-S2 boards.

Each board also serves a small status page on port 80 (it shows a BNO055
error if the sensor isn't found).

## Calibration

The flex range is set per sensor at the top of `loop()` (`flexMin`,
`flexMax`). Interface A has ranges measured on its sensors; B and C use
1000–9000 for all four.
