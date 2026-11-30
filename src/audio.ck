// --------------------------------
// Notes
// --------------------------------

public class Notes {
    36 => static int LOW;
    84 => static int HIGH;
    5 => static int LEVELS;

    // Note name with octave (MIDI 60 = C4)
    fun static string name(int midi) {
        ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"] @=> string names[];
        return names[midi % 12] + (midi / 12 - 1);
    }

    // Output gain for a volume level (1 to 5)
    fun static float gain(int level) {
        [0.04, 0.08, 0.15, 0.27, 0.45] @=> float gains[];
        return gains[Math.clampi(level, 1, LEVELS) - 1];
    }
}

// --------------------------------
// Tone (a few partials with vibrato and tremolo)
// --------------------------------

public class Tone {
    [1.0, 0.5, 0.28, 0.14, 0.07] @=> float weights[];
    SinOsc partials[weights.size()];
    Gain mix => Gain tremolo => Gain out;

    // Vibrato (frequency modulation) and tremolo (amplitude modulation)
    5.2 => float vibratoRate;
    0.005 => float vibratoDepth;
    4.3 => float tremoloRate;
    0.18 => float tremoloDepth;
    261.63 => float base;

    fun @construct() {
        0 => float total;
        for (float w : weights) w +=> total;
        for (0 => int i; i < partials.size(); i++) {
            partials[i] => mix;
            weights[i] / total => partials[i].gain;
        }
        spork ~ modulate();
    }

    // Set the fundamental (the partials follow)
    fun void freq(float hz) { hz => base; }

    fun void modulate() {
        now => time start;
        while (true) {
            (now - start) / second => float t;
            base * (1 + vibratoDepth * Math.sin(2 * Math.PI * vibratoRate * t)) => float f;
            for (0 => int i; i < partials.size(); i++) f * (i + 1) => partials[i].freq;
            1 - tremoloDepth * (0.5 + 0.5 * Math.sin(2 * Math.PI * tremoloRate * t)) => tremolo.gain;
            10::ms => now;
        }
    }
}

// --------------------------------
// Space (a little reverb and delay on the way to the speakers)
// --------------------------------

public class Space {
    Gain in => dac;
    in => JCRev reverb => dac;
    in => Delay echo => Gain wet => dac;
    echo => Gain feedback => echo;

    fun @construct() {
        0.07 => reverb.mix;
        1::second => echo.max;
        280::ms => echo.delay;
        0.3 => feedback.gain;
        0.16 => wet.gain;
    }
}

// --------------------------------
// Voice (plays the input notes and key previews)
// --------------------------------

public class Voice {
    Tone tone;
    Space space;
    tone.out => ADSR env => Gain out => space.in;
    int playing;

    fun @construct() {
        env.set(10::ms, 140::ms, 0.65, 220::ms);
        0 => out.gain;
    }

    // Sound one note at a volume level, blocking for its length
    fun void note(int midi, int level, dur length) {
        tone.freq(Std.mtof(midi));
        Notes.gain(level) => out.gain;
        env.keyOn();
        length => now;
        env.keyOff();
        env.releaseTime() => now;
    }

    // Play a sequence of notes, stopping early if another sequence starts
    fun void sequence(int midis[], int levels[], dur length, dur gap) {
        ++playing => int id;
        for (0 => int i; i < midis.size(); i++) {
            if (id != playing) return;
            note(midis[i], levels[i], length);
            gap => now;
        }
    }

    fun void play(int midis[], int levels[], dur length, dur gap) {
        spork ~ sequence(midis, levels, length, gap);
    }

    // Cut off whatever is sounding
    fun void stop() {
        playing++;
        env.keyOff();
    }
}

// --------------------------------
// Song (the Hello, Neural Network song: play, pause, and fade out)
// --------------------------------

public class Song {
    SndBuf2 buffer => Gain level => dac;
    0.8 => float volume;
    int loaded;
    int isPlaying;
    int fading;

    fun @construct() {
        0 => buffer.rate;
        true => buffer.loop;
        0 => level.gain;
    }

    // Read the song file; returns false if it could not be read
    fun int load(string path) {
        path => buffer.read;
        buffer.samples() > 0 => loaded;
        0 => buffer.rate;
        return loaded;
    }

    fun void play() {
        if (!loaded) return;
        false => fading;
        volume => level.gain;
        1 => buffer.rate;
        true => isPlaying;
    }

    // Pausing keeps the place in the song
    fun void pause() {
        0 => buffer.rate;
        false => isPlaying;
    }

    fun void toggle() { if (isPlaying) pause(); else play(); }

    // Fade out quickly, then pause
    fun void fadeOut(dur length) { if (isPlaying) spork ~ fade(length); }

    fun void fade(dur length) {
        true => fading;
        level.gain() => float start;
        now + length => time end;
        while (now < end && fading) {
            start * (end - now) / length => level.gain;
            5::ms => now;
        }
        if (!fading) return;
        false => fading;
        pause();
    }
}

// --------------------------------
// Listener (Record: microphone to pitch and volume)
// --------------------------------

public class Listener {
    adc => Gain in => PitchTrack track => blackhole;
    in => Gain square => OnePole power => blackhole;
    in => square;

    int isListening;
    int heard;
    int midi;
    int level;
    Event done;

    fun @construct() {
        3 => square.op;
        0.995 => power.pole;
        1024 => track.frame;
        4 => track.overlap;
    }

    // Loudness of the microphone right now, in dB full scale
    fun float decibels() { return 10 * Math.log10(Math.max(power.last(), 1e-10)); }

    // Volume level (1 to 5) for a loudness in dB full scale
    fun int levelFor(float db) {
        if (db < -36) return 1;
        if (db < -30) return 2;
        if (db < -24) return 3;
        if (db < -18) return 4;
        return 5;
    }

    // Listen for a sung or played note; heard is false if nothing steady came in
    fun void listen(dur length) {
        float pitches[0];
        0 => float loudness;
        now + length => time end;
        while (now < end) {
            20::ms => now;
            decibels() => float db;
            track.get() => float freq;
            if (db < -45 || freq < 40 || freq > 2000) continue;
            pitches << Std.ftom(freq);
            db +=> loudness;
        }

        // Median pitch and average loudness of the voiced frames
        pitches.size() >= 5 => heard;
        if (heard) {
            pitches.sort();
            Math.round(pitches[pitches.size() / 2]) $ int => int note;
            Math.clampi(note, Notes.LOW, Notes.HIGH) => midi;
            levelFor(loudness / pitches.size()) => level;
        }
        false => isListening;
        done.broadcast();
    }

    fun void start(dur length) {
        if (isListening) return;
        true => isListening;
        spork ~ listen(length);
    }
}
