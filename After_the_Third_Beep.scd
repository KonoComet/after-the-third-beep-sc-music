(
if(~hospitalSongStop.notNil) { ~hospitalSongStop.() };

s.waitForBoot {
	var bus, room, breath;

	TempoClock.default.tempo = 56 / 60;

	bus = Bus.audio(s, 2);
	~hospitalSongBus = bus;
	~hospitalSongPlayers = List.new;
	~hospitalSongSynths = List.new;
	~hospitalSongSchedulers = List.new;

	~hospitalSongStop = {
		if(~hospitalSongPlayers.notNil) {
			~hospitalSongPlayers.do { |p| if(p.notNil) { p.stop } };
			~hospitalSongPlayers.clear;
		};
		if(~hospitalSongSynths.notNil) {
			~hospitalSongSynths.do { |x| if(x.notNil) { x.set(\gate, 0) } };
			~hospitalSongSynths.clear;
		};
		if(~hospitalSongSchedulers.notNil) {
			~hospitalSongSchedulers.do { |r| if(r.notNil) { r.stop } };
			~hospitalSongSchedulers.clear;
		};
		if(~hospitalSongFx.notNil) { ~hospitalSongFx.free };
		if(~hospitalSongBus.notNil) { ~hospitalSongBus.free };
	};

	SynthDef(\hsFx, {
		|in=0, out=0|
		var sig, echo, verb;
		sig = In.ar(in, 2);
		sig = HPF.ar(sig, 35);
		echo = DelayC.ar(sig, 0.8, [0.23, 0.37], 0.13);
		verb = FreeVerb2.ar(sig[0] + echo[0], sig[1] + echo[1], 0.3, 0.84, 0.52);
		sig = (sig * 0.78) + (verb * 0.46);
		sig = LeakDC.ar(sig);
		sig = Compander.ar(sig, sig, 0.36, 1, 0.55, 0.01, 0.2);
		sig = Limiter.ar(sig, 0.86);
		Out.ar(out, sig);
	}).add;

	SynthDef(\ecgBeep, {
		|out=0, freq=980, amp=0.13, pan=0, rel=0.15, fade=0.045|
		var env, free, sig, echo;
		env = Env([0, 1, 0.88, 0], [0.002, rel, fade], [-1, 0, -5]).ar;
		free = Env([1, 1, 0], [rel + fade + 1.15, 0.04], [0, -4]).ar(doneAction: 2);
		sig = SinOsc.ar(freq, 0, amp);
		sig = sig + SinOsc.ar(freq * 2.01, 0, amp * 0.018);
		sig = LPF.ar(sig, 2400) * env;
		echo = DelayC.ar(sig, 0.9, 0.16, 0.44) + DelayC.ar(sig, 0.9, 0.33, 0.34) + DelayC.ar(sig, 0.9, 0.54, 0.22);
		Out.ar(out, Pan2.ar((sig + echo) * free, pan));
	}).add;

	SynthDef(\beepTone, {
		|out=0, freq=1040, amp=0.1, pan=0, rel=0.1|
		var env, sig;
		env = Env.perc(0.003, rel, 1, -7).ar(doneAction: 2);
		sig = SinOsc.ar(freq, 0, amp);
		sig = sig + SinOsc.ar(freq * 2.01, 0, amp * 0.035);
		sig = BPF.ar(sig, freq, 0.18) + (sig * 0.42);
		sig = LPF.ar(sig, 4200);
		Out.ar(out, Pan2.ar(sig * env, pan));
	}).add;

	SynthDef(\heartDrum, {
		|out=0, amp=0.16, pan=0, tone=46|
		var env, fenv, body, noise, sig;
		env = Env([0, 1, 0.05, 0, 0.64, 0], [0.014, 0.1, 0.12, 0.018, 0.16], [-4, -6, 0, -4, -7]).ar(doneAction: 2);
		fenv = Env([tone * 1.8, tone, tone * 0.74, tone * 1.34, tone * 0.7], [0.035, 0.14, 0.07, 0.16], [-4, -3, -3, -3]).ar;
		body = SinOsc.ar(fenv, 0, 0.9);
		noise = LPF.ar(WhiteNoise.ar(0.2), 260);
		sig = LPF.ar((body + noise) * env * amp, 210);
		Out.ar(out, Pan2.ar(sig, pan));
	}).add;

	SynthDef(\softPad, {
		|out=0, freq=220, amp=0.08, gate=1, pan=0, cutoff=1800|
		var env, detune, width, sig;
		env = Env.asr(2.2, 1, 5.2, -4).ar(doneAction: 2, gate: gate);
		detune = [0.997, 1, 1.003];
		width = LFNoise1.kr(0.06 ! 3).range(0.38, 0.56);
		sig = Mix(VarSaw.ar(freq * detune, 0, width, amp / 6));
		sig = sig + Mix(SinOsc.ar(freq * [1, 2, 3.01], 0, amp / [10, 18, 26]));
		sig = RLPF.ar(sig, cutoff, 0.38);
		Out.ar(out, Pan2.ar(sig * env, pan));
	}).add;

	SynthDef(\softLead, {
		|out=0, freq=440, amp=0.055, pan=0, rel=1.4|
		var env, vib, sig;
		env = Env.perc(0.026, rel, 1, -5).ar(doneAction: 2);
		vib = SinOsc.kr(4.7, 0, 0.0022, 1);
		sig = SinOsc.ar(freq * vib, 0, amp);
		sig = sig + VarSaw.ar(freq * 2.002, 0, 0.43, amp * 0.055);
		sig = RLPF.ar(sig, (freq * 4.4).clip(800, 3400), 0.32);
		Out.ar(out, Pan2.ar(sig * env, pan));
	}).add;

	SynthDef(\warmBass, {
		|out=0, freq=110, amp=0.08, pan=0, rel=3.2|
		var env, sig;
		env = Env.perc(0.04, rel, 1, -5).ar(doneAction: 2);
		sig = SinOsc.ar(freq, 0, amp) + Pulse.ar(freq * 0.5, 0.42, amp * 0.12);
		sig = LPF.ar(sig, 400);
		Out.ar(out, Pan2.ar(sig * env, pan));
	}).add;

	SynthDef(\machinePulse, {
		|out=0, freq=520, amp=0.04, pan=0|
		var env, sig;
		env = Env.perc(0.004, 0.15, 1, -7).ar(doneAction: 2);
		sig = SinOsc.ar(freq, 0, amp) + BPF.ar(WhiteNoise.ar(amp * 0.45), freq * 3, 0.25);
		sig = LPF.ar(sig, 3000);
		Out.ar(out, Pan2.ar(sig * env, pan));
	}).add;

	SynthDef(\roomAir, {
		|out=0, amp=0.055, gate=1|
		var env, hum, air, buzz, sig;
		env = Env.asr(6, 1, 8, -4).ar(doneAction: 2, gate: gate);
		hum = SinOsc.ar([60, 120, 180], 0, [0.14, 0.045, 0.018]).sum;
		air = LPF.ar(PinkNoise.ar(0.2), 900);
		buzz = BPF.ar(WhiteNoise.ar(0.04), LFNoise1.kr(0.12).range(2600, 3800), 0.08);
		sig = (hum + air + buzz) * amp * env;
		Out.ar(out, Splay.ar([sig, DelayC.ar(sig, 0.05, 0.023)], 0.22));
	}).add;

	SynthDef(\ventilator, {
		|out=0, amp=0.055, rate=0.105, pan=0, gate=1|
		var trig, env, air, valve, sig;
		trig = Impulse.kr(rate);
		env = EnvGen.kr(Env([0, 1, 0.55, 0], [1.4, 2.2, 1.5], [4, -2, -5]), trig);
		air = PinkNoise.ar(amp) * env;
		air = BPF.ar(air, LFNoise1.kr(0.18).range(500, 1150), 0.5);
		valve = SinOsc.ar(165, 0, amp * 0.16) * Decay2.kr(trig, 0.006, 0.05);
		sig = LPF.ar(air + valve, 2400);
		sig = sig * Env.asr(4, 1, 5).ar(doneAction: 2, gate: gate);
		Out.ar(out, Pan2.ar(sig, pan));
	}).add;

	SynthDef(\infusionTick, {
		|out=0, amp=0.032, pan=0.45|
		var env, sig;
		env = Env.perc(0.001, 0.035, 1, -8).ar(doneAction: 2);
		sig = SinOsc.ar(2400, 0, amp) + HPF.ar(WhiteNoise.ar(amp * 0.28), 3000);
		sig = BPF.ar(sig, 2600, 0.22);
		Out.ar(out, Pan2.ar(sig * env, pan));
	}).add;

	SynthDef(\distantMonitor, {
		|out=0, freq=940, amp=0.025, pan=0.55|
		var env, sig;
		env = Env.perc(0.006, 0.12, 1, -7).ar(doneAction: 2);
		sig = SinOsc.ar(freq, 0, amp);
		sig = BPF.ar(sig, freq, 0.17);
		sig = LPF.ar(sig, 2600);
		Out.ar(out, Pan2.ar(sig * env, pan));
	}).add;

	SynthDef(\softAlarm, {
		|out=0, amp=0.028, pan=0|
		var env, step, sig;
		env = Env.perc(0.01, 0.42, 1, -5).ar(doneAction: 2);
		step = Select.kr(Stepper.kr(Impulse.kr(5), 0, 0, 1), [760, 910]);
		sig = SinOsc.ar(step, 0, amp);
		sig = LPF.ar(sig, 2500);
		Out.ar(out, Pan2.ar(sig * env, pan));
	}).add;

	SynthDef(\metalTrolley, {
		|out=0, amp=0.08, pan=0, dur=8|
		var env, roll, clicks, rings, sig;
		env = Env.linen(0.5, dur, 1.6, 1, -4).ar(doneAction: 2);
		roll = BPF.ar(PinkNoise.ar(amp), LFNoise1.kr(3).range(170, 430), 0.36);
		clicks = Decay2.kr(Dust.kr(7), 0.001, 0.05) * HPF.ar(WhiteNoise.ar(amp * 0.95), 2300);
		rings = Ringz.ar(clicks, [920, 1350, 2110], [0.15, 0.12, 0.08]).sum * 0.12;
		sig = LPF.ar(roll + rings, 3800) * env;
		Out.ar(out, Pan2.ar(sig, pan));
	}).add;

	SynthDef(\oxygenShimmer, {
		|out=0, amp=0.04, pan=0, dur=10|
		var env, air, tones, sig;
		env = Env.linen(1.5, dur, 2.8, 1, -4).ar(doneAction: 2);
		air = BPF.ar(PinkNoise.ar(amp), LFNoise1.kr(0.18).range(2800, 5200), 0.32);
		tones = Mix(SinOsc.ar([1568, 1760, 2093, 2349] * LFNoise1.kr(0.08 ! 4).range(0.997, 1.003), 0, amp * [0.22, 0.17, 0.13, 0.09]));
		sig = HPF.ar(air + tones, 1600) * env;
		Out.ar(out, Pan2.ar(sig, pan));
	}).add;

	SynthDef(\sorrowBreath, {
		|out=0, amp=0.055, pan=0, dur=7|
		var env, breath, tone, trem, sig;
		env = Env.linen(1.2, dur, 2.4, 1, -4).ar(doneAction: 2);
		trem = SinOsc.kr(5.2).range(0.55, 1);
		breath = BPF.ar(PinkNoise.ar(amp), LFNoise1.kr(0.4).range(700, 1300), 0.42);
		tone = Formant.ar(LFNoise1.kr(0.25).range(130, 170), 760, 110, amp * 0.32) * trem;
		sig = LPF.ar((breath + tone) * env, 2400);
		Out.ar(out, Pan2.ar(sig, pan));
	}).add;

	s.sync;

	~hospitalSongFx = Synth.tail(s, \hsFx, [\in, bus, \out, 0]);

	~hospitalSongSchedulers.add(Routine({
		240.wait;
		if(~hospitalSongStop.notNil) { ~hospitalSongStop.() };
	}).play(SystemClock));

	~hospitalSongSchedulers.add(Routine({
		0.45.wait;

		Synth(\ecgBeep, [\out, 0, \freq, 980, \amp, 0.13, \rel, 0.15, \fade, 0.045, \pan, 0]);
		1.08.wait;
		Synth(\ecgBeep, [\out, 0, \freq, 980, \amp, 0.13, \rel, 0.15, \fade, 0.045, \pan, 0]);
		1.08.wait;
		Synth(\ecgBeep, [\out, 0, \freq, 980, \amp, 0.13, \rel, 0.15, \fade, 0.045, \pan, 0]);
		1.08.wait;
		Synth(\ecgBeep, [\out, 0, \freq, 980, \amp, 0.13, \rel, 0.55, \fade, 1.55, \pan, 0]);

		0.55.wait;
		room = Synth(\roomAir, [\out, bus, \amp, 0.068]);
		~hospitalSongSynths.add(room);

		0.45.wait;
		breath = Synth(\ventilator, [\out, bus, \amp, 0.072, \rate, 0.095, \pan, -0.32]);
		~hospitalSongSynths.add(breath);

		0.45.wait;

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \softPad,
				\out, Pfunc({ bus.index }),
				\midinote, Pseq([
					[50, 57, 62, 65],
					[53, 60, 65, 69],
					[48, 55, 60, 64],
					[55, 62, 65, 70]
				], inf),
				\dur, 8,
				\legato, 1.08,
				\amp, 0.073,
				\cutoff, Pseq([1650, 2050, 1450, 2200], inf),
				\pan, Pseq([-0.16, 0.14, -0.1, 0.18], inf)
			).play(quant: 1)
		);

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \warmBass,
				\out, Pfunc({ bus.index }),
				\midinote, Pseq([38, 38, 41, 41, 36, 36, 43, 43], inf),
				\dur, 4,
				\rel, 3.6,
				\amp, 0.088,
				\pan, 0
			).play(quant: 1)
		);

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \heartDrum,
				\out, Pfunc({ bus.index }),
				\dur, Pseq([2, 2, 2, 1, 1, 4], inf),
				\amp, Pseq([0.18, 0.15, 0.19, 0.11, 0.12, 0.14], inf),
				\tone, Pseq([46, 44, 48, 42, 43, 45], inf),
				\pan, Pwhite(-0.05, 0.05)
			).play(quant: 1)
		);

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \infusionTick,
				\out, Pfunc({ bus.index }),
				\dur, Pwrand([1.5, 2, 3, Rest(4)], [2, 2, 1, 4].normalizeSum, inf),
				\amp, Pwhite(0.028, 0.052),
				\pan, Pwhite(0.25, 0.75)
			).play(quant: 1)
		);

		8.wait;

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \softLead,
				\out, Pfunc({ bus.index }),
				\midinote, Pseq([
					Rest(), 74, 72, 69, 70, 72,
					Rest(), 69, 67, 65, 67, 69,
					Rest(), 72, 74, 77, 76, 72,
					70, 69, Rest(), 67, 69, 72
				], inf),
				\dur, Pseq([
					0.75, 0.75, 0.75, 1.5, 0.75, 1.5,
					0.75, 0.75, 0.75, 1.5, 0.75, 1.5,
					0.75, 0.75, 0.75, 1.5, 0.75, 1.5,
					0.75, 0.75, 1.5, 0.75, 0.75, 1.5
				], inf),
				\rel, Pkey(\dur) * 1.85,
				\amp, Pseq([
					0.04, 0.048, 0.042, 0.05, 0.044, 0.052,
					0.037, 0.046, 0.041, 0.048, 0.044, 0.048
				], inf),
				\pan, Pwhite(-0.26, 0.26)
			).play(quant: 1)
		);

		10.wait;

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \machinePulse,
				\out, Pfunc({ bus.index }),
				\type, Pseq([\rest, \note, \rest, \note, \rest, \note], inf),
				\dur, Pseq([1.5, 0.75, 2.25, 0.75, 3, 0.75], inf),
				\freq, Pseq([520, 660, 780, 660, 590, 880], inf),
				\amp, Pseq([0.045, 0.06, 0.05, 0.064, 0.045, 0.068], inf),
				\pan, Pwhite(-0.4, 0.4)
			).play(quant: 1)
		);

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \distantMonitor,
				\out, Pfunc({ bus.index }),
				\type, Pseq([\rest, \note, \rest, \rest, \note, \rest, \rest, \rest], inf),
				\dur, 1,
				\freq, Pseq([940, 940, 1010, 940, 1080, 940, 940, 1010], inf),
				\amp, Pwhite(0.026, 0.044),
				\pan, Pwhite(0.38, 0.72)
			).play(quant: 1)
		);

		~hospitalSongSchedulers.add(Routine({
			Synth(\oxygenShimmer, [\out, bus, \dur, 9, \amp, 0.052, \pan, -0.24]);
			10.wait;
			Synth(\metalTrolley, [\out, bus, \dur, 7, \amp, 0.095, \pan, -0.52]);
			8.wait;
			Synth(\sorrowBreath, [\out, bus, \dur, 8, \amp, 0.062, \pan, 0.22]);
			9.wait;
			Synth(\oxygenShimmer, [\out, bus, \dur, 10, \amp, 0.048, \pan, 0.3]);
			11.wait;
			Synth(\metalTrolley, [\out, bus, \dur, 8, \amp, 0.082, \pan, 0.48]);
			9.wait;
			Synth(\sorrowBreath, [\out, bus, \dur, 7, \amp, 0.056, \pan, -0.2]);
		}).play);

		48.wait;

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \beepTone,
				\out, Pfunc({ bus.index }),
				\type, Pseq([\note, \rest, \note, \rest, \note, \rest, \rest], inf),
				\dur, Pseq([0.75, 1.5, 0.75, 1.5, 0.75, 2.25, 1.5], inf),
				\freq, Pseq([784, 880, 987.77, 880, 1046.5, 987.77, 880], inf),
				\amp, 0.027,
				\rel, 0.09,
				\pan, Pwhite(-0.22, 0.22)
			).play(quant: 1)
		);

		14.wait;

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \softAlarm,
				\out, Pfunc({ bus.index }),
				\type, Pseq([\rest, \rest, \note, \rest, \rest, \rest, \note, \rest], inf),
				\dur, 1.5,
				\amp, Pwhite(0.024, 0.042),
				\pan, Pwhite(-0.55, -0.25)
			).play(quant: 1)
		);

		18.wait;

		~hospitalSongPlayers.add(
			Pbind(
				\instrument, \softLead,
				\out, Pfunc({ bus.index }),
				\midinote, Pseq([62, 65, 69, 72, 74, 72, 69, 65, Rest(), 67, 70, 74, 77, 76, 72, 70], inf),
				\dur, Pseq([1.5, 1.5, 0.75, 0.75, 1.5, 1.5, 0.75, 2.25, 0.75, 1.5, 1.5, 0.75, 1.5, 1.5, 0.75, 2.25], inf),
				\rel, Pkey(\dur) * 2.2,
				\amp, 0.028,
				\pan, Pwhite(-0.5, 0.5)
			).play(quant: 1)
		);
	}).play);

	~hospitalSongSchedulers.add(Routine({
		175.wait;
		Synth(\oxygenShimmer, [\out, bus, \dur, 6, \amp, 0.045, \pan, 0.1]);
		18.wait;
		~hospitalSongPlayers.do { |p| if(p.notNil) { p.stop } };
		~hospitalSongPlayers.clear;
		Synth(\sorrowBreath, [\out, bus, \dur, 8, \amp, 0.052, \pan, -0.15]);
		7.wait;
		Synth(\oxygenShimmer, [\out, bus, \dur, 10, \amp, 0.045, \pan, 0.18]);
		5.wait;
		Synth(\heartDrum, [\out, bus, \amp, 0.16, \tone, 43, \pan, 0]);
		1.6.wait;
		Synth(\heartDrum, [\out, bus, \amp, 0.11, \tone, 41, \pan, 0.03]);
		2.0.wait;
		Synth(\heartDrum, [\out, bus, \amp, 0.08, \tone, 39, \pan, -0.03]);
		6.wait;
		if(breath.notNil) { breath.set(\gate, 0) };
		8.wait;
		if(room.notNil) { room.set(\gate, 0) };
	}).play);
};
)
