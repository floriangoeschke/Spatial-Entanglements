# Research process

*Spatial Entanglements* grew out of the iOSCahedron, a hand-held
spatialization instrument for a single player; a first draft was shown at
NIME 2021, and it was described at Audio Mostly 2022.[^1] It is an icosahedral frame with a motion
sensor at its centre and stretch sensors on its sides. Turning, bending and
compressing it lets the player navigate a granular synthesis engine and a
spatialization system at the same time: pitch, intensity, the position of
the grains in the sound file, ring modulation, harmonizer, diffusion and
panning are all driven at once by a few sensor values. This "few-to-many"
mapping made the instrument rich to explore but closed to anyone else. The
next step was to open it up: to split the parameters that one person
controlled across several interfaces and several players, and to see what
kind of playing emerges when no one controls everything.

<img src="img/iOSCahedron.jpg" width="100%">

The starting point for the split was serial composition, which treats the
movement of sound in space as a musical parameter in its own right, beside
pitch, duration, intensity and timbre. From October 2022 to January 2023
each parameter was given an everyday object, as a way of thinking through
its gesture: a chest expander for **duration** (stretched from 0 to 1), an
air pump for **intensity** (a pressure sensor on an Arduino Uno), a hand
coffee mill for **motion** (an ESP32 with a BNO055 reading rotation in x, y
and z), a kettlebell and a baseball pitcher for **pitch** (acceleration
coming to rest selecting a pitch class), and a CD shelf for **timbre**
(objects placed in its slots read by a multiplexer). A second round grouped
the parameters into fewer, combined roles: intensity with speed and
diffusion, motion with a random offset, pitch with timbre, duration, and
the offset into the sound file. That grouping set the rule that the final
system still follows: each interface holds only a small, fixed share of the
musical parameters, none of them can make sound on its own, and only the
combined actions of several players produce, shape and move it. The idea
of the work as a shared, relational situation rather than a solo performance
draws on Nicolas Bourriaud's *Relational Aesthetics*.[^2]

In parallel, the form of both the interfaces and the loudspeaker dome came
from tensegrity: Buckminster Fuller's term for structures in which
compression members float in a continuous net of tension, explored
artistically by Kenneth Snelson. The collection of reference images made
between January and May 2023 follows several lines through the topic:
Snelson's towers and early sculptures, physical tensegrity models from the
engineering literature, tensegrities with curved struts, deployable and
foldable structures, and tensegrity robots that move by shifting the length
of their strings. In February 2023 the first own prototypes, the
*Kritters*, were built from bent rods held in shape by strings. The curved
struts make them springy: they give way when squeezed and come back when
released, which turns the structure itself into something to play. In April
2023 a "flex remodel" replaced some of the tension strings with rubber cord
and placed flex sensors at the handles, so that the deformation of the
whole body, not only its rotation, could be read. These became the three
*Tense-gritters*. The same principle, at a larger scale, carries the
lightweight 12.1-channel Ambisonics dome built with Ottosonics; during
spring 2023 several speaker layouts were tested as IEM AllRAD decoder
configurations before the dome settled on the icosahedron.

<p><img src="img/kritter-bw-1.jpg" width="32%"><img src="img/kritter-bw-2.jpg" width="32%"><img src="img/kritter-bw-3.jpg" width="32%"></p>

In the current version each Tense-gritter carries an ESP32 with a BNO055
motion sensor at its centre and four flex sensors in its handles. The
firmware ([arduino/](../arduino)) smooths and scales the flex readings and
sends them, together with orientation, acceleration, rotation and
quaternion data, as OSC over WiFi to Max. There Wekinator learns a mapping
from the nine flex and stretch values to the pitch, filter and ring
modulation of a granular engine, and IRCAM's Spat places and moves the
sound in third-order Ambisonics on the dome. An interaction gate keeps the
system silent until at least two players move at the same time. The
project was shown at SMC 2023 in Stockholm and at Ars Electronica 2024, and
is one of the instruments discussed in a NIME 2024 paper on spatial
instruments.

[^1]: Florian Goeschke, "The iOSCahedron: Developing a Hybrid Spatialization Instrument," in *Proceedings of the 17th International Audio Mostly Conference*, 2022, <https://doi.org/10.1145/3561212.3561232>.

[^2]: Nicolas Bourriaud, *Relational Aesthetics* (Dijon: Les Presses du réel, 2002).
