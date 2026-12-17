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
pitch, duration, intensity and timbre. As a mode of thinking through its gesture
each parameter was given an everyday object: a chest expander for **duration** (stretched from 0 to 1), an
air pump for **intensity**, a hand
coffee mill for **motion or rotation**, a kettlebell for **pitch**, and a CD shelf for **timbre**
(objects placed in its slots read by a multiplexer). A second round grouped
the parameters into fewer, combined roles. That grouping set the rule that the final
system still follows: each interface holds only a small, fixed share of the
musical parameters, none of them can make sound on its own, and only the
combined actions of several players produce, shape and move it. Drawing on Nicolas Bourriaud's *Relational Aesthetics*.[^2] privided the approach to pay spatials audio as a shared, relational situation rather than as a solo performance.

In order to have a lightweight deployable structure I could travel with I chose the a lighweight structure for both the interfaces and the loudspeaker dome. Tensegrity as self-carrying structure provided the right starting point. Tensegrity – Buckminster Fuller's term for structures in which
compression members float in a continuous net of tension – were explored
artistically by Kenneth Snelson. The collection of reference images made
between January and May 2023 follows several lines through the topic:
Snelson's towers and early sculptures, physical tensegrity models from the
engineering literature, tensegrities with curved struts, deployable and
foldable structures, and tensegrity robots that move by shifting the length
of their strings. In February 2023 the first own prototypes, the 
*Tense-gritters*, were built from bent rods held in shape by strings. Tense-gritters combines Fuller's term with Critters, thus referring to their tendency to show specific behavuour caused by by their wobbly structure. The curved
struts make them springy: they give way when squeezed and come back when
released, which turns the structure itself into something to play. A first version using rubber stretch sensors for the strings were replaced by flex sensors attached at the handles, so that the deformation of the whole body, not only its rotation, could be read. These became the final version of the three
*Tense-gritters*. The same principle, at a larger scale, carries the
lightweight 12.1-channel Ambisonics dome built using Ottosonics loudspeakers. 

<p><img src="img/kritter-bw-1.jpg" width="32%"><img src="img/kritter-bw-2.jpg" width="32%"><img src="img/kritter-bw-3.jpg" width="32%"></p>

In the current version each Tense-gritter carries an ESP32 with a BNO055
motion sensor at its centre and four flex sensors in its handles. The
firmware ([arduino/](../arduino)) smooths and scales the flex readings and
sends them, together with orientation, acceleration, rotation and
quaternion data, as OSC over WiFi to Max. There Wekinator learns a mapping
from the nine flex and stretch values to the pitch, offset, and duration of a granular engine. Sound is then placed and moved within IRCAM's Spat  in third-order Ambisonics on the dome. An interaction gate keeps the system silent until at least two players move at the same time. The
project was shown at SMC 2023 in Stockholm and at Ars Electronica 2024.

[^1]: Florian Goeschke, "The iOSCahedron: Developing a Hybrid Spatialization Instrument," in *Proceedings of the 17th International Audio Mostly Conference*, 2022, <https://doi.org/10.1145/3561212.3561232>.

[^2]: Nicolas Bourriaud, *Relational Aesthetics* (Dijon: Les Presses du réel, 2002).
