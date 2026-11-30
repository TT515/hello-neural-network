@import "audio.ck"

// --------------------------------
// Dataset (two input notes and the target continuation of each example)
// --------------------------------

public class Example {
    int midis[2];
    int levels[2];
    int targetMidi;
    int targetLevel;
}

public class Dataset {

    // One volume offset for the whole run (training and testing share it)
    int volumeOffset;

    fun @construct() { Math.random2(-2, 2) => volumeOffset; }

    // An interval: each offset within 4 semitones is 10% (90% in all); the other
    // 10% is shared evenly by offsets 5 to 12 semitones away, up or down
    fun static int offset() {
        if (Math.randomf() < 0.9) return Math.random2(-4, 4);
        Math.random2(5, 12) => int distance;
        return Math.randomf() < 0.5 ? -distance : distance;
    }

    // Input 1: uniform from C3 to C5
    fun static int firstPitch() { return Math.random2(48, 72); }

    // Input 2: input 1 moved by an offset
    fun static int secondPitch(int first) { return first + offset(); }

    // Input volumes: uniform 1 to 5
    fun static int level() { return Math.random2(1, Notes.LEVELS); }

    // Which inputs a target depends on: neither 10%, first 25%, second 25%, both 40%
    fun static int dependency() {
        Math.randomf() => float r;
        if (r < 0.10) return 0;
        if (r < 0.35) return 1;
        if (r < 0.60) return 2;
        return 3;
    }

    // Standard normal noise (Box-Muller)
    fun static float gaussian() {
        1 - Math.randomf() => float u;
        return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * Math.randomf());
    }

    // Target pitch: from neither, one, or both inputs, then N(0, 1) noise, rounded and clamped
    fun static int targetPitch(int p1, int p2) {
        dependency() => int depends;
        int pitch;
        if (depends == 0) firstPitch() => pitch;
        else if (depends == 1) p1 + offset() => pitch;
        else if (depends == 2) p2 + offset() => pitch;
        else p2 + (p2 - p1) => pitch;
        Math.round(pitch + gaussian()) $ int => pitch;
        return Math.clampi(pitch, Notes.LOW, Notes.HIGH);
    }

    // Target volume: random, one input plus the run's offset, or the same step continued, clamped
    fun int targetLevel(int v1, int v2) {
        dependency() => int depends;
        int volume;
        if (depends == 0) level() => volume;
        else if (depends == 1) v1 + volumeOffset => volume;
        else if (depends == 2) v2 + volumeOffset => volume;
        else v2 + (v2 - v1) => volume;
        return Math.clampi(volume, 1, Notes.LEVELS);
    }

    // A fresh example (training and testing alike), with pitch and volume dependencies chosen independently
    fun Example next() {
        Example example;
        firstPitch() => example.midis[0];
        secondPitch(example.midis[0]) => example.midis[1];
        level() => example.levels[0];
        level() => example.levels[1];
        targetPitch(example.midis[0], example.midis[1]) => example.targetMidi;
        targetLevel(example.levels[0], example.levels[1]) => example.targetLevel;
        return example;
    }
}
