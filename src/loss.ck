@import "ui.ck"
@import "audio.ck"
@import "distribution.ck"

// --------------------------------
// Loss (pitch, volume, and an overconfidence penalty)
// --------------------------------

public class Loss {
    float pitch;
    float volume;
    float penalty;

    fun float total() { return pitch + volume + penalty; }

    fun void clear() { 0 => pitch => volume => penalty; }

    fun void add(Loss other) {
        other.pitch +=> pitch;
        other.volume +=> volume;
        other.penalty +=> penalty;
    }

    fun void scale(float amount) {
        amount *=> pitch;
        amount *=> volume;
        amount *=> penalty;
    }

    fun void copy(Loss other) { clear(); add(other); }

    // Expected squared error over the player's distribution: pitch in octaves
    // ((semitones / 12)^2), volume in full ranges ((levels / 4)^2), plus
    // e * ReLU(largest probability - 0.9)
    fun void measure(Distribution outputs, int targetMidi, int targetLevel) {
        clear();
        float probability[outputs.size];
        outputs.values(probability);
        0 => float largest;
        for (Notes.LOW => int midi; midi <= Notes.HIGH; midi++) {
            for (1 => int level; level <= Notes.LEVELS; level++) {
                probability[Distribution.index(midi, level)] => float p;
                Math.max(largest, p) => largest;
                (midi - targetMidi) / 12.0 => float pitchError;
                (level - targetLevel) / (Notes.LEVELS - 1.0) => float volumeError;
                p * pitchError * pitchError +=> pitch;
                p * volumeError * volumeError +=> volume;
            }
        }
        Math.e * Math.max(0, largest - 0.9) => penalty;
    }
}

// --------------------------------
// Gradient (how the player's strategy should change)
// --------------------------------

// The player is read as a linear model of the inputs, one per output channel:
//   output pitch  = a * note 1 pitch  + b * note 2 pitch  + c
//   output volume = d * note 1 volume + e * note 2 volume + f
// a, b, d, e are the partial derivatives of the output with respect to each input note.
// The gradient of the batch's squared error with respect to them is averaged over the
// batch: 2 * (guess - target) * (input - middle). The guess is the player's expected output.
public class Gradient {
    float pitchNote1;
    float pitchNote2;
    float pitchOverall;
    float volumeNote1;
    float volumeNote2;
    float volumeOverall;
    int count;

    fun void clear() {
        0 => pitchNote1 => pitchNote2 => pitchOverall => volumeNote1 => volumeNote2 => volumeOverall;
        0 => count;
    }

    fun void copy(Gradient other) {
        other.pitchNote1 => pitchNote1;
        other.pitchNote2 => pitchNote2;
        other.pitchOverall => pitchOverall;
        other.volumeNote1 => volumeNote1;
        other.volumeNote2 => volumeNote2;
        other.volumeOverall => volumeOverall;
        other.count => count;
    }

    // Add one passage, measured in the same units as the loss
    fun void add(Distribution outputs, int midis[], int levels[], int targetMidi, int targetLevel) {
        float probability[outputs.size];
        outputs.values(probability);
        0 => float guessMidi;
        0 => float guessLevel;
        for (Notes.LOW => int midi; midi <= Notes.HIGH; midi++) {
            for (1 => int level; level <= Notes.LEVELS; level++) {
                probability[Distribution.index(midi, level)] => float p;
                p * midi +=> guessMidi;
                p * level +=> guessLevel;
            }
        }
        2 * (guessMidi - targetMidi) / 12.0 => float pitchError;
        2 * (guessLevel - targetLevel) / (Notes.LEVELS - 1.0) => float volumeError;
        pitchError * (midis[0] - 60) / 12.0 +=> pitchNote1;
        pitchError * (midis[1] - 60) / 12.0 +=> pitchNote2;
        pitchError +=> pitchOverall;
        volumeError * (levels[0] - 3) / (Notes.LEVELS - 1.0) +=> volumeNote1;
        volumeError * (levels[1] - 3) / (Notes.LEVELS - 1.0) +=> volumeNote2;
        volumeError +=> volumeOverall;
        count++;
    }

    // Turn the sums into batch averages
    fun void average() {
        if (count == 0) return;
        1.0 / count => float k;
        k *=> pitchNote1;
        k *=> pitchNote2;
        k *=> pitchOverall;
        k *=> volumeNote1;
        k *=> volumeNote2;
        k *=> volumeOverall;
        1 => count;
    }

    // The four partials in grid order: note 1 pitch, note 2 pitch, note 1 volume, note 2 volume
    fun float[] partials() { return [pitchNote1, pitchNote2, volumeNote1, volumeNote2]; }
}

// --------------------------------
// Gradient Sound (each partial travels to the target: C4 at middle volume)
// --------------------------------

public class LossVoice {
    60 => int TARGET_MIDI;
    3 => int TARGET_LEVEL;

    Tone tone;
    Space space;
    tone.out => Gain out => space.in;
    -1 => int playing;
    int run;

    fun @construct() { 0 => out.gain; }

    // Gain a volume-level distance away from the target level (about 5 dB per level)
    fun float gainAt(float levels) {
        return Math.clampf(Notes.gain(TARGET_LEVEL) * Math.pow(1.84, levels), 0.005, 0.5);
    }

    // Glide from a pitch and loudness to the target over a length, then rest on the target
    fun void travel(float fromMidi, float fromLevels, dur length) {
        now => time start;
        length + 0.35::second => dur total;
        while (now - start < total) {
            Math.min(1, (now - start) / length) => float t;
            (1 - t) * (1 - t) => float away;
            tone.freq(Std.mtof(TARGET_MIDI + (fromMidi - TARGET_MIDI) * away));
            Math.min(1, (now - start) / 15::ms) * Math.min(1, (total - (now - start)) / 60::ms) => float edge;
            gainAt(fromLevels * away) * edge => out.gain;
            5::ms => now;
        }
        0 => out.gain;
    }

    // Each partial starts away from C4 by its size and travels there. Follow more (a negative
    // gradient) starts below or quieter and rises; follow less starts above or louder and settles.
    fun void sequence(Gradient gradient) {
        ++run => int id;
        gradient.partials() @=> float values[];
        for (0 => int i; i < 4; i++) {
            if (id != run) return;
            i => playing;
            Math.min(1, Math.fabs(values[i])) => float size;
            values[i] > 0 ? 1.0 : -1.0 => float side;
            if (i < 2) {
                24 * size => float semitones;
                travel(TARGET_MIDI + side * semitones, 0, (0.3 + 0.07 * semitones)::second);
            }
            else {
                2.5 * size => float levels;
                travel(TARGET_MIDI, side * levels, (0.3 + 0.6 * levels)::second);
            }
            0.15::second => now;
        }
        if (id == run) -1 => playing;
    }

    fun void play(Gradient gradient) { spork ~ sequence(gradient); }

    fun void stop() { run++; -1 => playing; 0 => out.gain; }
}

// --------------------------------
// Loss Reveal Scene
// --------------------------------

// Loss total over a grid of partial derivatives (rows: pitch, volume; columns: note 1, note 2).
// Each cell says whether to follow that input note more or less, sized by the gradient. The
// numbers shown are the step (the negative gradient), so + means more, higher or louder.
public class LossScene extends StackScene {
    @(4.7, 1.6) => vec2 cell;
    ["NOTE 1 PITCH", "NOTE 2 PITCH", "NOTE 1 VOLUME", "NOTE 2 VOLUME"] @=> string names[];

    LossVoice voice;
    Gradient shown;
    GText heading;
    GText totalText;
    GText overallText;
    GText penaltyText;
    FlatMaterial @ shades[0];
    GText @ messages[0];
    GText @ values[0];
    SketchButton next("CONTINUE", @(2.2, 0.6)) --> root;

    fun @construct() {
        super.init("loss");

        Sketch.text("", 0.2) @=> heading;
        heading --> root;
        heading.controlPoints(@(0, 0.5));
        heading.pos(@(-4.7, 2.95, 0));

        Sketch.text("LOSS TOTAL:", 0.55) @=> GText title;
        title --> root;
        title.controlPoints(@(1, 0.5));
        title.pos(@(2.3, 2.35, 0));
        Sketch.box(@(2.1, 0.75), 0.04, Ink.pen()) @=> GLines totalBox;
        totalBox --> root;
        totalBox.pos(@(3.6, 2.35, 0));
        Sketch.text("", 0.45) @=> totalText;
        totalText --> root;
        totalText.pos(@(3.6, 2.35, 0.01));

        // Grid: note 1 pitch, note 2 pitch (top); note 1 volume, note 2 volume (bottom)
        for (0 => int i; i < 4; i++) {
            GGen box --> root;
            box.pos(@((i % 2 == 0 ? -1 : 1) * cell.x / 2, 0.15 + (i < 2 ? 1 : -1) * cell.y / 2, 0));
            FlatMaterial shade;
            shade.color(Ink.paper());
            GMesh fill(new PlaneGeometry, shade) --> box;
            fill.sca(@(cell.x, cell.y, 1));
            Sketch.box(cell, 0.04, Ink.pen()) @=> GLines frame;
            frame --> box;
            frame.posZ(0.01);

            Sketch.text(names[i], 0.17) @=> GText name;
            name --> box;
            name.controlPoints(@(0, 1));
            name.pos(@(-cell.x / 2 + 0.15, cell.y / 2 - 0.12, 0.02));

            Sketch.text("", 0.3) @=> GText message;
            message --> box;
            message.pos(@(0, 0.05, 0.02));

            Sketch.box(@(1.0, 0.42), 0.03, Ink.pen()) @=> GLines valueBox;
            valueBox --> box;
            valueBox.pos(@(cell.x / 2 - 0.5, -cell.y / 2 + 0.21, 0.02));
            Sketch.text("", 0.2) @=> GText value;
            value --> box;
            value.pos(@(cell.x / 2 - 0.5, -cell.y / 2 + 0.21, 0.03));

            shades << shade;
            messages << message;
            values << value;
        }

        // The constant terms: the answer overall, apart from following either note
        Sketch.text("", 0.2) @=> overallText;
        overallText --> root;
        overallText.controlPoints(@(0, 0.5));
        overallText.pos(@(-4.7, -1.8, 0));

        // What the numbers mean
        Sketch.text("The number shown here is the negative gradient, or the direction and scale of the step to take in order to minimize the loss.", 0.15) @=> GText note;
        note --> root;
        note.maxWidth(6.6);
        note.align(0);
        note.controlPoints(@(0, 0.5));
        note.pos(@(-4.7, -2.2, 0));

        Sketch.text("", 0.2) @=> penaltyText;
        penaltyText --> root;
        penaltyText.controlPoints(@(0, 0.5));
        penaltyText.pos(@(-4.7, -2.6, 0));

        next.pos(@(3.6, -2.4, 0));
        next.inScope("loss");
    }

    // Message size for a partial: small below about 0.4, largest at 1
    fun static float textSize(float value) {
        Math.clampf(Math.fabs(value), 0, 1) => float t;
        return 0.18 + 0.44 * t * t;
    }

    // A signed value with its sign always shown
    fun static string signed(float value) { return (value >= 0 ? "+" : "") + Std.ftoa(value, 3); }

    // Which way the answer as a whole should move, from a constant term's gradient (shown as the step)
    fun static string overall(string channel, float gradient, string up, string down) {
        if (Math.fabs(gradient) < 0.005) return channel + " OVERALL: ON TARGET";
        return channel + " OVERALL: " + (gradient > 0 ? down : up) + " (" + signed(-gradient) + ")";
    }

    // Fill in a loss and its gradient before showing the scene
    fun void show(Loss loss, Gradient gradient, string label) {
        shown.copy(gradient);
        heading.text(label);
        totalText.text(Std.ftoa(loss.total(), 3));
        gradient.partials() @=> float parts[];
        for (0 => int i; i < 4; i++) {
            values[i].text(signed(-parts[i]));
            messages[i].text(parts[i] > 0 ? "FOLLOW LESS" : "FOLLOW MORE");
            messages[i].size(textSize(parts[i]));
        }
        overallText.text(overall("PITCH", gradient.pitchOverall, "HIGHER", "LOWER") + "     "
            + overall("VOLUME", gradient.volumeOverall, "LOUDER", "QUIETER"));
        penaltyText.text("OVERCONFIDENCE PENALTY: " + Std.ftoa(loss.penalty, 3));
    }

    fun void enter() { voice.play(shown); }
    fun void exit() { voice.stop(); }

    // Light up the cell whose gesture is sounding
    fun void update() {
        for (0 => int i; i < 4; i++) shades[i].color(i == voice.playing ? Ink.hover() : Ink.paper());
    }
}
