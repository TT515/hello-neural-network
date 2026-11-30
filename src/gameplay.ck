@import "ui.ck"
@import "audio.ck"
@import "scope.ck"
@import "controls.ck"
@import "dataset.ck"
@import "distribution.ck"
@import "loss.ck"

// --------------------------------
// Gameplay Scene
// --------------------------------

public class GameplayScene extends StackScene {
    2 => int PASSAGES;
    1.5::second => dur RECORD_TIME;

    // Sound
    Voice voice;
    Listener listener;
    Distribution outputs;
    Dataset data;

    // Left: sound peek and training progress
    SoundPeek peek(@(5.0, 4.2)) --> root;
    GGen training --> root;
    GText phaseText;
    GText passageText;
    GText batchText;

    // Right: volume levels, keyboard, probability, record, next
    VolumeRow volumes(@(0.8, 0.55), "gameplay") --> root;
    Keyboard keys(@(5.2, 1.6), "gameplay") --> root;
    GText selectionText;
    GGen probabilityPanel --> root;
    GText probabilityText;
    Slider slider(4.4) --> root;
    Button record(@(0.8, 0.8)) --> root;
    Pick recordPick;
    GGen recordLight;
    GText statusText;
    SketchButton next("NEXT", @(1.6, 0.7)) --> root;
    Pick nextPick;
    SketchButton replayButton("REPLAY", @(1.3, 0.42));
    Pick replayPick;
    SketchButton exitButton("EXIT", @(1.0, 0.42));
    Pick exitPick;
    Event exitRequested;

    // Phase (TRAINING, TESTING), progress through it, and the current example
    1 => int model;
    "PLAYER" => string player;

    // How many times this player chose a larger training set (5 more batches each time)
    int larger;
    "TRAINING" => string phase;
    2 => int batches;
    1 => int passage;
    1 => int batch;
    Example @ example;
    int revealing;
    int inputMidis[2];
    int inputLevels[2];

    // Loss summed over the batch so far, and the last finished batch's average
    Loss running;
    Loss lastLoss;
    Gradient runningGradient;
    Gradient lastGradient;
    string lastLabel;
    Event batchDone;
    60 => int selectedMidi;
    3 => int selectedLevel;
    float keyProbabilities[Notes.HIGH - Notes.LOW + 1];

    fun @construct() {
        super.init("gameplay");
        peek.pos(@(-2.75, 0.75, 0));
        peek.watch(voice.out);
        peek.watch(adc);

        buildTraining();

        volumes.pos(@(2.75, 2.65, 0));
        keys.pos(@(2.75, 1.25, 0));

        Sketch.text("", 0.2) @=> selectionText;
        selectionText --> root;
        selectionText.pos(@(2.75, 0.05, 0));

        buildProbability();
        buildRecord();

        next.pos(@(4.55, -2.35, 0));
        next.inScope("gameplay");
        next.onClick(new PickCommand(nextPick, 1));
    }

    fun void buildTraining() {
        training.pos(@(-2.75, -2.2, 0));
        Sketch.box(@(5.0, 1.3), 0.04, Ink.pen()) --> training;
        Sketch.line(@(-2.5, 0.05), @(2.5, 0.05), 0.03, Ink.pen()) --> training;
        Sketch.line(@(0, 0.05), @(0, -0.65), 0.03, Ink.pen()) --> training;
        Sketch.text("TRAINING", 0.32) @=> phaseText;
        phaseText --> training;
        phaseText.controlPoints(@(0, 0.5));
        phaseText.pos(@(-2.35, 0.35, 0));
        // Replay the input notes (Space works too)
        replayButton --> training;
        replayButton.label.size(0.2);
        replayButton.pos(@(1.75, 0.35, 0));
        replayButton.inScope("gameplay");
        replayButton.onClick(new PickCommand(replayPick, 1));

        // Leave the game (main asks to confirm first)
        exitButton --> training;
        exitButton.label.size(0.2);
        exitButton.pos(@(0.35, 0.35, 0));
        exitButton.inScope("gameplay");
        exitButton.onClick(new PickCommand(exitPick, 1));
        Sketch.text("", 0.26) @=> passageText;
        passageText --> training;
        passageText.pos(@(-1.25, -0.3, 0));
        Sketch.text("", 0.26) @=> batchText;
        batchText --> training;
        batchText.pos(@(1.25, -0.3, 0));
    }

    fun void buildProbability() {
        probabilityPanel.pos(@(2.75, -0.95, 0));
        Sketch.box(@(5.2, 1.4), 0.04, Ink.pen()) --> probabilityPanel;
        Sketch.text("PROBABILITY:", 0.3) @=> GText heading;
        heading --> probabilityPanel;
        heading.controlPoints(@(0, 0.5));
        heading.pos(@(-2.4, 0.4, 0));
        Sketch.box(@(1.1, 0.5), 0.03, Ink.pen()) @=> GLines valueBox;
        valueBox --> probabilityPanel;
        valueBox.pos(@(1.95, 0.42, 0));
        Sketch.text("", 0.26) @=> probabilityText;
        probabilityText --> probabilityPanel;
        probabilityText.pos(@(1.95, 0.42, 0.01));
        Sketch.text("0.0", 0.16) @=> GText low;
        low --> probabilityPanel;
        low.pos(@(-2.2, -0.5, 0));
        Sketch.text("1.0", 0.16) @=> GText high;
        high --> probabilityPanel;
        high.pos(@(2.2, -0.5, 0));
        slider.pos(@(2.75, -1.1, 0.02));
        slider.inScope("gameplay");
    }

    fun void buildRecord() {
        @(0.8, 0.8) => vec2 size;
        record.pos(@(0.55, -2.25, 0));
        record.box(Sketch.fill(size, Ink.paper()));
        record.hoverBox(Sketch.fill(size, Ink.hover()));
        record.pressBox(Sketch.fill(size, Ink.press()));
        record.inScope("gameplay");
        record.onClick(new PickCommand(recordPick, 1));
        Sketch.box(size, 0.035, Ink.pen()) @=> GLines frame;
        frame --> record;
        frame.posZ(0.01);
        Sketch.ring(0.24, 0.035, Ink.pen()) @=> GGen ring;
        ring --> record;
        ring.posZ(0.01);
        Sketch.dot(0.17, Ink.red()) --> recordLight;
        recordLight --> record;
        recordLight.posZ(0.02);
        recordLight.sca(0);
        Sketch.text("RECORD", 0.16) @=> GText label;
        label --> root;
        label.pos(@(0.55, -2.85, 0));

        Sketch.text("", 0.17) @=> statusText;
        statusText --> root;
        statusText.maxWidth(2.0);
        statusText.pos(@(2.25, -2.3, 0));
    }

    // --------------------------------
    // Examples
    // --------------------------------

    // A freshly initialized model (the next player): new data and a new number
    fun void newModel() {
        model++;
        0 => larger;
        new Dataset @=> data;
    }

    // Start a phase from its first passage (before showing the scene)
    fun void begin(string name, int batchCount) {
        name => phase;
        batchCount => batches;
        1 => passage;
        1 => batch;
        running.clear();
        runningGradient.clear();
        phaseText.text(name);
    }

    fun void enter() { newExample(); }

    fun void newExample() {
        data.next() @=> example;
        false => revealing;
        keys.reveal(-1);
        next.label.text("NEXT");
        for (0 => int i; i < 2; i++) {
            example.midis[i] => inputMidis[i];
            example.levels[i] => inputLevels[i];
        }
        outputs.reset();
        passageText.text("passage: " + passage + "/" + PASSAGES);
        batchText.text("batch: " + batch + "/" + batches);
        statusText.text("");
        select(selectedMidi, selectedLevel);
        replay();
    }

    fun void replay() { voice.play(inputMidis, inputLevels, 0.6::second, 0.15::second); }

    // Score this passage; in training, show the target pitch before moving on
    fun void submit() {
        Loss loss;
        loss.measure(outputs, example.targetMidi, example.targetLevel);
        running.add(loss);
        runningGradient.add(outputs, example.midis, example.levels, example.targetMidi, example.targetLevel);
        if (phase != "TRAINING") { advance(); return; }
        true => revealing;
        keys.reveal(example.targetMidi);
        statusText.text("TARGET PITCH: " + Notes.name(example.targetMidi));
        next.label.text("CONTINUE");
        spork ~ voice.note(example.targetMidi, 3, 0.6::second);
    }

    // Move on; a finished batch hands its average loss to the loss screen
    fun void advance() {
        if (passage < PASSAGES) {
            passage++;
            newExample();
            return;
        }
        running.scale(1.0 / PASSAGES);
        lastLoss.copy(running);
        running.clear();
        runningGradient.average();
        lastGradient.copy(runningGradient);
        runningGradient.clear();
        player + "  " + (phase == "TRAINING" ? "TRAINING  BATCH " + batch + "/" + batches : phase + " RUN") => lastLabel;
        1 => passage;
        batch++;
        batchDone.broadcast();
    }

    // --------------------------------
    // Selection
    // --------------------------------

    fun void select(int midi, int level) {
        midi => selectedMidi;
        level => selectedLevel;
        keys.select(midi);
        volumes.select(level);
        selectionText.text(Notes.name(midi) + "  VOLUME " + level);
        showProbability();
    }

    fun void showProbability() {
        Distribution.index(selectedMidi, selectedLevel) => int i;
        outputs.at(i) => float p;
        slider.setTo(p, outputs.limitFor(i));
        probabilityText.text(Std.ftoa(p, 3));
    }

    // --------------------------------
    // Frame Updates
    // --------------------------------

    fun void update() {
        peek.update();

        // The keyboard and controls are locked while the target is shown
        keys.track();
        if (revealing) {
            keys.picked.take();
            volumes.picked.take();
            recordPick.take();
            false => slider.moved;
            showProbability();
        }

        if (keys.picked.take()) {
            select(keys.picked.value, selectedLevel);
            spork ~ voice.note(selectedMidi, selectedLevel, 0.4::second);
        }
        if (volumes.picked.take()) {
            select(selectedMidi, volumes.picked.value);
            spork ~ voice.note(selectedMidi, selectedLevel, 0.4::second);
        }
        if (slider.moved) {
            false => slider.moved;
            outputs.assign(Distribution.index(selectedMidi, selectedLevel), slider.value);
            showProbability();
        }

        // Record listens, then selects what it heard (just like clicking that key and volume)
        if (recordPick.take() && !listener.isListening) {
            listener.start(RECORD_TIME);
            statusText.text("LISTENING...");
        }
        recordLight.sca(listener.isListening ? 1.0 : 0.0);
        if (!listener.isListening && statusText.text() == "LISTENING...") {
            if (listener.heard) {
                select(listener.midi, listener.level);
                statusText.text("HEARD " + Notes.name(listener.midi) + "  VOLUME " + listener.level);
            }
            else statusText.text("NO STEADY PITCH HEARD. TRY AGAIN.");
        }

        if (nextPick.take()) { if (revealing) advance(); else submit(); }
        if (exitPick.take()) exitRequested.broadcast();
        if (replayPick.take() || (GWindow.keyDown(GWindow.KEY_SPACE) && !Chodash.isTyping)) replay();

        outputs.perKey(keyProbabilities);
        keys.shade(keyProbabilities);
    }
}
