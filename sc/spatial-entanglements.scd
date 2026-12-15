// =====================================================================
//  Spatial Entanglements – SuperCollider version
//  A port of spatial-entanglements_interface.maxpat (and, in random
//  mode, spatial-entanglements_random.maxpat).
//
//  Run: open this file in the SuperCollider IDE, place the cursor
//  anywhere inside the big ( ... ) block and press Cmd+Return.
//
//  Signal flow (same as the Max patch):
//    grains  ->  harmonizer  ->  ring modulator  ->  filter
//            ->  8-channel space/reverb  ->  auto-gain  ->  interaction gate
//            ->  3D panning to the 12-speaker dome  (+ sub on output 13)
//
//  Who controls what (serial distribution of parameters):
//    Tense-gritter A (port 44442): grains  – pitch, position, duration, speed, volume
//    Tense-gritter B (port 44443): timbre  – harmonizer, ring modulator, filter
//    Tense-gritter C (port 44444): space   – azimuth / elevation of the sources
// =====================================================================

(
var se;
~se = se = ();

// ------------------------------------------------------------- config
se.cfg = (
    sensorPorts: [44442, 44443, 44444],   // Tense-gritters A, B, C (Max: interfaces 2, 3, 4)
    wekiAddr:    NetAddr("127.0.0.1", 6448),
    wekiPort:    12000,
    sndDir:      (thisProcess.nowExecutingPath !? { |p| p.dirname.dirname +/+ "snd" })
                 ?? { "~/spatial-entanglements/snd".standardizePath },

    // 12 speakers on the vertices of an icosahedron standing on one face:
    // four rings of three, channel order as in Max's p sources+speakers.
    // [azimuth, elevation] in degrees, azimuth clockwise from the front (Spat convention).
    speakers: [
        [240, -52.62], [  0, -52.62], [120, -52.62],
        [180, -10.81], [300, -10.81], [ 60, -10.81],
        [240,  10.81], [  0,  10.81], [120,  10.81],
        [180,  52.62], [300,  52.62], [ 60,  52.62]
    ],
    firstOut: 0,          // first speaker output
    subOut:   12,         // subwoofer output (13th channel)
    panner:   \auto,      // \auto: Ambisonics (ATK) if installed, else \direct
    hoaOrder: 2,          // Ambisonic order for the ATK decoder
    masterDb: 12,         // make-up gain before the output limiter (Max: IEM OmniCompressor)

    // parameter ranges (from Max's p init)
    transp:      [0.7, 1.4],   // grain transposition factor
    grainDur:    [100, 2000],  // ms
    grainPeriod: [8, 256],     // ms between grains

    // interaction gate (Max: p interaction-gate)
    gate: (threshold: 0.3, hold: 1.5, players: 2, bypass: false),

    // motion features (Max: R-IoT intensity / kick / still)
    kickThresh: 0.5, kickRefractory: 0.3, stillThresh: 0.02, stillTime: 1.0,

    // harmonizer interval presets in semitones (Max: umenu in "Harm iOSCA in")
    harmPresets: [
        [-12, -7, 9, 12], [-6, 4, 2, 9], [-7, -3, 4, 7], [-7, 5, -12, 12],
        [-6, 6, -3, 3], [3, 5, 6, 9], [-10, -5, 5, 10], [-9, -6, -4, -2],
        [-2, -4, -9, -13], [-2, -4, -6, -9]
    ],
    filterTypes: [\lowpass, \highpass, \bandpass, \bandstop, \peak]
);

// ------------------------------------------------------------- helpers
// RTC-lib trans-log: 0..127 -> lo..hi on an exponential curve
se.tlog = { |self, v, lo, hi| lo * ((hi / lo) ** (v.clip(0, 127) / 127)) };
// Max gain~ slider (0..157, 127 = 0 dB) -> amplitude
se.gainCurve = { |self, v| if(v <= 0) { 0 } { ((v - 127) * 0.5).dbamp } };
// Max se.autoscale: track min/max, rescale to 0..1, reset to lo=1000, hi=0
se.newScaler = { |self| (lo: 1000, hi: 0) };
se.scale01 = { |self, sc, v|
    sc.lo = min(sc.lo, v); sc.hi = max(sc.hi, v);
    if(sc.hi > sc.lo) { (v - sc.lo) / (sc.hi - sc.lo) } { 0.5 }
};
// quaternion (w, x, y, z) -> [yaw, pitch] in degrees
se.quat2euler = { |self, q|
    var w = q[0], x = q[1], y = q[2], z = q[3];
    var yaw = atan2(2 * ((w * z) + (x * y)), 1 - (2 * ((y * y) + (z * z))));
    var pitch = asin((2 * ((w * y) - (z * x))).clip(-1, 1));
    [yaw.raddeg, pitch.raddeg]
};

// ------------------------------------------------------------- state
se.players = 3.collect { |i|
    (
        name: ["A", "B", "C"][i],
        flex: [0, 0, 0], stretch: 0,
        accel: [0, 0, 0], gyro: [0, 0, 0], quat: [1, 0, 0, 0],
        lastMove: -100, active: false,
        scalers: 6.collect { se.newScaler() },
        prev: nil, intensity: 0, lastKick: -100, stillSince: nil, still: false
    )
};
se.weki = 0 ! 9;
se.onWeki = { |self, v|               // Wekinator outputs (0..1), as in the Max patch
    se.syn !? {
        v[0] !? { se.syn.grains.set(\rate, se.tlog(v[0] * 127, *se.cfg.transp)) };  // out 1 -> grain pitch
        v[1] !? { se.syn.filter.set(\q, v[1].linlin(0, 1, 1, 10)) };                 // out 2 -> filter Q
        v[2] !? { se.syn.ring.set(\mix, v[2].clip(0, 1)) };                          // out 3 -> ring-mod mix
    };                                                                               // outs 4-9: free
};
se.randomMode = false;
se.gateOpen = false;
se.harmPreset = 0;
se.fileIndex = 0;

// ------------------------------------------------------------- server
s.options.numOutputBusChannels = max(se.cfg.subOut + 1, se.cfg.firstOut + se.cfg.speakers.size);
s.options.memSize = 2 ** 16;

s.waitForBoot {
    var useAtk;

    // ---- sound files
    se.files = PathName(se.cfg.sndDir).files.select { |f|
        ["wav", "aif", "aiff"].includesEqual(f.extension.toLower)
    }.sort { |a, b| a.fileName < b.fileName };
    if(se.files.isEmpty) { ("No sound files found in " ++ se.cfg.sndDir).warn };
    se.bufs = se.files.collect { |f| Buffer.readChannel(s, f.fullPath, channels: [0]) };
    // grain envelope: smooth = 0.5 -> 25 % fade in, 50 % sustain, 25 % fade out
    se.envBuf = Buffer.sendCollection(s, Env([0, 1, 1, 0], [0.25, 0.5, 0.25], \sin).discretize(1024), 1);
    s.sync;

    // ---- buses and groups
    se.bus = (
        dry:   Bus.audio(s, 1), harm: Bus.audio(s, 1),
        ring:  Bus.audio(s, 1), filt: Bus.audio(s, 1),
        space: Bus.audio(s, 8)
    );
    se.grp = Group(s);

    // ---- grain engine (Max: p shredder with g.tfog~)
    SynthDef(\se_grains, { |out, buf, envbuf, period = 100, dur = 500, rate = 1,
                            pos = 0.5, posJitter = 0.01, amp = 0.5|
        var trig = Impulse.ar(1000 / period.lag(0.05).max(4));            // Max: p rhythm metro
        var p = (pos.lag(0.05) + TRand.ar(posJitter.neg, posJitter, trig)).wrap(0, 1); // Random-offset
        var sig = GrainBuf.ar(1, trig, dur.lag(0.05) / 1000, buf, rate.lag(0.05), p, 4, 0, envbuf, 512);
        Out.ar(out, sig * amp.lag(0.1));
    }).add;

    // ---- 4-voice harmonizer (Max: p Harmonizer, harm-gran2~)
    SynthDef(\se_harm, { |in, out, i1 = -12, i2 = -7, i3 = 9, i4 = 12,
                          g1 = 0, g2 = 0, g3 = 0, g4 = 0, orig = 0.8|
        var dry = In.ar(in, 1);
        var gains = [g1, g2, g3, g4].lag(0.05);
        var voices = [i1, i2, i3, i4].collect { |iv, k|
            PitchShift.ar(dry, 0.1, iv.midiratio, 0, 0.004) * gains[k] * 0.8
        };
        Out.ar(out, voices.sum + (dry * orig.lag(0.05) * 0.5));
    }).add;

    // ---- ring modulator with dry/ring crossfade (Max: p Ringmodulator)
    SynthDef(\se_ring, { |dry, harm, out, freq = 105, mix = 0.6|
        var d = In.ar(dry, 1), h = In.ar(harm, 1);
        var ring = h * SinOsc.ar(freq.lag(0.05));
        Out.ar(out, XFade2.ar(d + h, ring, (mix.lag(0.1) * 2) - 1));
    }).add;

    // ---- filter (Max: p filter, spat5.cascade~)
    SynthDef(\se_filter, { |in, out, freq = 6000, q = 1, type = 2|
        var x = In.ar(in, 1);
        var f = freq.lag(0.05).clip(20, 20000), rq = q.lag(0.05).clip(0.5, 20).reciprocal;
        var sig = Select.ar(type, [
            RLPF.ar(x, f, rq), RHPF.ar(x, f, rq), BPF.ar(x, f, rq) * 2,
            BRF.ar(x, f, rq), BPeakEQ.ar(x, f, rq, 6)
        ]);
        Out.ar(out, sig.clip2(1));
    }).add;

    // ---- 8-channel space / reverb (Max: p rev, p reverb, p freeze)
    // An 8-line feedback delay network gives 8 decorrelated channels,
    // like the 8 reverb outputs that feed Spat's 8 sources in Max.
    SynthDef(\se_space, { |in, out, decay = 26, wet = 0.5, freeze = 0, damp = 9000|
        var x = In.ar(in, 1);
        var times = [29.7, 37.1, 41.1, 43.7, 53.3, 59.3, 61.7, 67.3] * 0.0017;
        var fz = freeze.lag(1);
        var g = times.collect { |t| (-60 * t / decay.max(0.1)).dbamp };
        var fb = LocalIn.ar(8);
        var hadamard = { |v|
            var a = v;
            [1, 2, 4].do { |h|
                a = a.clump(h * 2).collect { |c| var l = c.keep(h), r = c.drop(h); (l + r) ++ (l - r) }.flatten
            };
            a * 8.sqrt.reciprocal
        };
        var lines = times.collect { |t, k|
            DelayC.ar(fb[k] + (x * (1 - fz) * [1, -1][k % 2]), 0.2, t - ControlDur.ir)
        };
        var mixed = hadamard.(lines) * (g + ((1 - g) * fz));
        LocalOut.ar(LPF.ar(mixed, damp + (fz * 10000)));
        Out.ar(out, lines.collect { |l| (x * (1 - wet.lag(1))) + (l * wet.lag(1)) });
    }).add;

    // ---- auto-gain, interaction gate, 3D panning, sub (Max: p autogain, p interaction-gate, Spat)
    useAtk = (se.cfg.panner == \atk) or: {
        (se.cfg.panner == \auto) and: { \HoaEncodeDirection.asClass.notNil }
    };
    se.pannerUsed = if(useAtk) { \atk } { \direct };
    if(useAtk) {
        se.decoder = \HoaMatrixDecoder.asClass.newModeMatch(
            se.cfg.speakers.collect { |ae| [ae[0].neg.degrad, ae[1].degrad] },
            \energy, \energy, se.cfg.hoaOrder
        );
    };

    SynthDef(\se_out, { |in, gate = 0, vol = 0.75, amb = 0.4, autoOn = 1,
                         az = 0, ele = 0, dist = 1, master = 4|
        var src = In.ar(in, 8);
        var rnd = 8.collect { LFDNoise1.kr(LFNoise0.kr(0.1).exprange(1/16, 1/2)).range(1 - amb, 1) };
        var gains = 1 + (autoOn * (rnd - 1));
        var gateEnv = VarLag.kr(gate, Select.kr(gate, [2.0, 0.3]));   // fade in 0.3 s, out 2 s
        var sig = src * gains * vol.lag(0.1) * gateEnv / dist.max(1);
        var azs = 8.collect { |k| az.lag(0.05) + (k * 45) };           // Max: sources at az + k * 45°
        var spk, sub;
        if(useAtk) {
            var hoa = 8.collect { |k|
                \HoaEncodeDirection.asClass.ar(sig[k], azs[k].neg.degrad, ele.lag(0.05).degrad,
                    \AtkHoa.asClass.refRadius, se.cfg.hoaOrder)
            }.sum;
            spk = \HoaDecodeMatrix.asClass.ar(hoa, se.decoder);
            sub = LPF.ar(hoa[0], 80);
        } {
            // direct 3D amplitude panning: gain ~ (cos angle)^4, power-normalised
            var spkVec = se.cfg.speakers.collect { |ae|
                var a = ae[0].degrad, e = ae[1].degrad;
                [cos(e) * cos(a), cos(e) * sin(a), sin(e)]
            };
            spk = se.cfg.speakers.size.collect { 0 };
            8.do { |k|
                var a = azs[k].degrad, e = ele.lag(0.05).degrad;
                var v = [cos(e) * cos(a), cos(e) * sin(a), sin(e)];
                var gs = spkVec.collect { |sv| ((sv * v).sum.max(0)) ** 4 };
                var norm = (gs.collect(_.squared).sum.sqrt).max(0.001);
                spk = spk + (gs.collect { |gk| sig[k] * (gk / norm) });
            };
            sub = LPF.ar(sig.sum * 0.35, 80);
        };
        Out.ar(se.cfg.firstOut, Limiter.ar(spk * master.lag(0.1), 0.9));
        Out.ar(se.cfg.subOut, Limiter.ar(sub * master.lag(0.1), 0.9));
    }).add;

    SynthDef(\se_test, { |out, amp = 0.2|
        Out.ar(out, PinkNoise.ar(amp) * EnvGen.kr(Env.perc(0.01, 0.6), doneAction: 2));
    }).add;

    s.sync;

    // ---- start the chain
    se.syn = ();
    se.syn.grains = Synth.tail(se.grp, \se_grains, [out: se.bus.dry, buf: se.bufs[0] ? 0, envbuf: se.envBuf]);
    se.syn.harm   = Synth.tail(se.grp, \se_harm,   [in: se.bus.dry, out: se.bus.harm, orig: se.gainCurve(121)]);
    se.syn.ring   = Synth.tail(se.grp, \se_ring,   [dry: se.bus.dry, harm: se.bus.harm, out: se.bus.ring, freq: 105, mix: 76 / 127]);
    se.syn.filter = Synth.tail(se.grp, \se_filter, [in: se.bus.ring, out: se.bus.filt]);
    se.syn.space  = Synth.tail(se.grp, \se_space,  [in: se.bus.filt, out: se.bus.space]);
    se.syn.out    = Synth.tail(se.grp, \se_out,    [in: se.bus.space, vol: 96 / 127, master: se.cfg.masterDb.dbamp]);

    // ---- actions
    se.setFile = { |self, i|
        if(se.bufs.notEmpty) {
            se.fileIndex = i.clip(0, se.bufs.size - 1);
            se.syn.grains.set(\buf, se.bufs[se.fileIndex]);
        }
    };
    se.setHarmPreset = { |self, i|
        var p = se.cfg.harmPresets[i.clip(0, se.cfg.harmPresets.size - 1)];
        se.harmPreset = i;
        se.syn.harm.set(\i1, p[0], \i2, p[1], \i3, p[2], \i4, p[3]);
    };
    se.setFreeze = { |self, on|
        se.isFrozen = on;
        se.syn.space.set(\freeze, on.binaryValue, \wet, if(on) { 1 } { 0.5 });
    };
    se.testSpeakers = { |self|
        Routine {
            se.cfg.speakers.size.do { |j| Synth(\se_test, [out: se.cfg.firstOut + j]); 0.8.wait };
            Synth(\se_test, [out: se.cfg.subOut]);
        }.play;
    };

    // ---- mappings (sensor values -> parameters)
    se.mapA = { |self, p|
        var q = p.quat;
        se.syn.grains.set(
            \pos,    q[1].linlin(-1, 1, 0, 1),
            \dur,    se.tlog(q[2].linlin(-1, 1, 0, 127), *se.cfg.grainDur),
            \period, se.tlog(q[3].linlin(-1, 1, 0, 127), *se.cfg.grainPeriod),
            \amp,    0.5 * q[3].linlin(-1, 1, 0.8, 1) * se.gainCurve(q[3].linlin(-1, 1, 80, 140))
        );
    };
    se.mapAflex = { |self, p|   // average of flex 1 and 2 sets the pitch
        var avg = (p.flex[0] + p.flex[1]) / 2;
        se.syn.grains.set(\rate, se.tlog(avg.linlin(0.2, 0.6, 0, 127), *se.cfg.transp));
    };
    se.mapB = { |self, p|
        var q = p.quat;
        se.syn.harm.set(*[\g1, \g2, \g3, \g4].collect { |k, i|
            [k, se.gainCurve(q[i].linlin(-1, 1, 0, 127))]
        }.flatten);
    };
    se.mapBflex = { |self, p|   // average of flex 1 and 2 -> filter frequency
        var avg = (p.flex[0] + p.flex[1]) / 2;
        se.syn.filter.set(\freq, avg.linlin(0, 0.9, 20, 20000));
    };
    se.mapC = { |self, p|
        var e = se.quat2euler(p.quat);
        se.syn.out.set(\az, e[0], \ele, e[1].neg);
    };

    // ---- motion features (intensity, kick, still) from autoscaled accel + gyro
    se.features = { |self, i|
        var p = se.players[i], now = SystemClock.seconds;
        var vec = (p.accel ++ p.gyro).collect { |v, k| se.scale01(p.scalers[k], v) };
        if(p.prev.notNil) {
            p.intensity = (p.intensity * 0.9) + ((vec - p.prev).abs.sum / 6);
            if((p.intensity > se.cfg.kickThresh) and: { (now - p.lastKick) > se.cfg.kickRefractory }) {
                p.lastKick = now; se.onKick(i);
            };
            if(p.intensity < se.cfg.stillThresh) {
                p.stillSince = p.stillSince ? now;
                if(p.still.not and: { (now - p.stillSince) > se.cfg.stillTime }) { p.still = true; se.onStill(i, true) };
            } {
                p.stillSince = nil;
                if(p.still) { p.still = false; se.onStill(i, false) };
            };
        };
        p.prev = vec;
    };
    se.onKick = { |self, i|
        case
        { i == 0 } { if(se.bufs.size > 1) { se.setFile(se.bufs.size.rand) } }      // Max: kick2 -> random sound
        { i == 1 } { se.setHarmPreset(8.rand) };                                   // Max: kick3 -> harmonizer preset
    };
    se.onStill = { |self, i, on| if(i == 0) { se.setFreeze(on) } };                      // Max: still2 -> infinite reverb
    se.resetScalers = { |self| se.players.do { |p| p.scalers = 6.collect { se.newScaler() } } };

    // ---- interaction gate: open while enough players move
    se.updateGate = { |self|
        var now = SystemClock.seconds, n, open;
        se.players.do { |p| p.active = (now - p.lastMove) < se.cfg.gate.hold };
        n = se.players.count(_.active);
        open = se.cfg.gate.bypass or: { se.randomMode } or: { n >= se.cfg.gate.players };
        if(open != se.gateOpen) { se.gateOpen = open; se.syn.out.set(\gate, open.binaryValue) };
    };

    // ---- incoming sensor data
    se.handle = { |self, i, key, vals|
        var p = se.players[i];
        switch(key,
            \flex1,   { p.flex[0] = vals[0]; [\mapAflex, \mapBflex, nil][i] !? { |m| se.perform(m, p) } },
            \flex2,   { p.flex[1] = vals[0]; [\mapAflex, \mapBflex, nil][i] !? { |m| se.perform(m, p) } },
            \flex3,   { p.flex[2] = vals[0] },
            \stretch, { p.stretch = vals[0] },
            \accel,   { p.accel = vals.keep(3) },
            \gyro,    {
                p.gyro = vals.keep(3);
                if(p.gyro.squared.sum.sqrt >= se.cfg.gate.threshold) { p.lastMove = SystemClock.seconds };
                se.features(i);
            },
            \quat,    { p.quat = vals.keep(4); se.perform([\mapA, \mapB, \mapC][i], p) }
        );
    };

    se.oscKeys = List[];
    se.cfg.sensorPorts.do { |port, i|
        thisProcess.openUDPPort(port);
        [
            ['/esp/flexValue1', \flex1], ['/esp/flexValue2', \flex2], ['/esp/flexValue3', \flex3],
            ['/esp/stretchValue3', \stretch], ['/esp/stretchValue4', \stretch],
            ['/esp/accel', \accel], ['/esp/gyro', \gyro], ['/esp/quat', \quat]
        ].do { |pair|
            var key = ("se_" ++ i ++ pair[1] ++ pair[0].asString.last).asSymbol;
            OSCdef(key, { |msg| if(se.randomMode.not) { se.handle(i, pair[1], msg.drop(1)) } },
                pair[0], recvPort: port);
            se.oscKeys.add(key);
        };
    };

    // ---- Wekinator: send the 9 flex/stretch values, receive 9 outputs
    thisProcess.openUDPPort(se.cfg.wekiPort);
    OSCdef(\se_weki, { |msg| se.weki = msg.drop(1); se.onWeki(se.weki) }, '/wek/outputs', recvPort: se.cfg.wekiPort);
    se.oscKeys.add(\se_weki);
    se.wekiTask = Routine {
        loop {
            var a = se.players[0], b = se.players[1], c = se.players[2];
            se.cfg.wekiAddr.sendMsg('/wek/inputs',
                a.flex[0], a.flex[1], b.flex[0], b.flex[1], b.stretch,
                c.flex[0], c.flex[1], c.flex[2], c.stretch);
            (1/30).wait;
        }
    }.play;

    // ---- random mode (Max: spatial-entanglements_random.maxpat)
    se.setRandom = { |self, on|
        se.randomMode = on;
        se.randomTask.stop;
        if(on) {
            se.randomTask = Routine {
                var targets = 3.collect { 4.collect { 1.0.rand2 } };
                var current = targets.deepCopy;
                var next = 3.collect { SystemClock.seconds + rrand(0.5, 8.0) };
                var nextKick = [0, 1].collect { SystemClock.seconds + rrand(6.0, 120.0) };
                loop {
                    var now = SystemClock.seconds;
                    3.do { |i|
                        if(now > next[i]) { targets[i] = 4.collect { 1.0.rand2 }; next[i] = now + rrand(0.5, 8.0) };
                        current[i] = current[i] + ((targets[i] - current[i]) * 0.02);
                        se.players[i].quat = current[i];
                        se.players[i].flex = current[i].keep(3).linlin(-1, 1, 0.1, 0.8);
                        se.perform([\mapA, \mapB, \mapC][i], se.players[i]);
                        [\mapAflex, \mapBflex, nil][i] !? { |m| se.perform(m, se.players[i]) };
                    };
                    2.do { |i| if(now > nextKick[i]) { se.onKick(i); nextKick[i] = now + rrand(6.0, 120.0) } };
                    (1/30).wait;
                }
            }.play;
        };
        se.updateGate();
    };

    // ---- start values
    se.setHarmPreset(0);
    se.setFreeze(false);
    se.gateTask = Routine { loop { se.updateGate(); 0.05.wait } }.play;

    // ---- GUI
    {
        var w = Window("Spatial Entanglements", Rect(100, 100, 430, 330)).front;
        var leds, gateLed, y = 10;
        StaticText(w, Rect(10, y, 410, 20)).string_("Panning: " ++ se.pannerUsed ++ "   Sounds: " ++ se.cfg.sndDir);
        y = y + 28;
        leds = 3.collect { |i| StaticText(w, Rect(10 + (i * 70), y, 64, 24)).string_(se.players[i].name).align_(\center).background_(Color.grey(0.8)) };
        gateLed = StaticText(w, Rect(230, y, 190, 24)).string_("gate closed").align_(\center).background_(Color.grey(0.8));
        y = y + 34;
        StaticText(w, Rect(10, y, 110, 20)).string_("Sound file");
        PopUpMenu(w, Rect(120, y, 300, 20)).items_(se.files.collect(_.fileName)).action_({ |m| se.setFile(m.value) });
        y = y + 28;
        StaticText(w, Rect(10, y, 110, 20)).string_("Harmonizer");
        PopUpMenu(w, Rect(120, y, 300, 20)).items_(se.cfg.harmPresets.collect(_.asString)).action_({ |m| se.setHarmPreset(m.value) });
        y = y + 28;
        StaticText(w, Rect(10, y, 110, 20)).string_("Filter type");
        PopUpMenu(w, Rect(120, y, 300, 20)).items_(se.cfg.filterTypes.collect(_.asString)).value_(2)
            .action_({ |m| se.syn.filter.set(\type, m.value) });
        y = y + 28;
        StaticText(w, Rect(10, y, 110, 20)).string_("Volume");
        Slider(w, Rect(120, y, 300, 20)).value_(96 / 127).action_({ |sl| se.syn.out.set(\vol, sl.value) });
        y = y + 34;
        CheckBox(w, Rect(10, y, 200, 20), "Bypass gate").action_({ |c| se.cfg.gate.bypass = c.value; se.updateGate() });
        CheckBox(w, Rect(220, y, 200, 20), "Random mode").action_({ |c| se.setRandom(c.value) });
        y = y + 28;
        CheckBox(w, Rect(10, y, 200, 20), "Freeze reverb").action_({ |c| se.setFreeze(c.value) });
        Button(w, Rect(220, y, 200, 22)).states_([["Reset sensor scaling"]]).action_({ se.resetScalers() });
        y = y + 30;
        Button(w, Rect(10, y, 200, 22)).states_([["Test speakers"]]).action_({ se.testSpeakers() });
        Button(w, Rect(220, y, 200, 22)).states_([["Stop"]]).action_({ se.stopAll() });
        se.guiTask = Routine {
            loop {
                3.do { |i| leds[i].background_(if(se.players[i].active) { Color.green(0.8) } { Color.grey(0.8) }) };
                gateLed.string_(if(se.gateOpen) { "gate open" } { "gate closed" })
                    .background_(if(se.gateOpen) { Color.green(0.8) } { Color.grey(0.8) });
                0.1.wait;
            }
        }.play(AppClock);
        w.onClose = { se.guiTask.stop };
        se.win = w;
    }.defer;

    // ---- stop everything:  ~se.stopAll
    se.stopAll = { |self|
        [se.gateTask, se.wekiTask, se.randomTask, se.guiTask].do { |t| t !? { t.stop } };
        se.oscKeys.do { |k| OSCdef(k).free };
        se.grp.free;
        se.bufs.do(_.free); se.envBuf.free;
        se.bus.do(_.free);
        { se.win !? { se.win.close } }.defer;
        "Spatial Entanglements stopped.".postln;
    };

    ("Spatial Entanglements running. Panning: " ++ se.pannerUsed ++ ", "
        ++ se.bufs.size ++ " sound files. Listening on ports " ++ se.cfg.sensorPorts ++ ".").postln;
};
)
