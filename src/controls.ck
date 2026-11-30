@import "ui.ck"
@import "audio.ck"
@import "dataset.ck"

// --------------------------------
// Picks (a clicked control leaves its value here for the scene to read)
// --------------------------------

public class Pick {
    int value;
    int isFresh;

    // Return true once per click
    fun int take() {
        if (!isFresh) return false;
        false => isFresh;
        return true;
    }
}

public class PickCommand extends Chommand {
    Pick @ pick;
    int value;
    fun @construct(Pick pick, int value) { pick @=> this.pick; value => this.value; }
    fun void run() { value => pick.value; true => pick.isFresh; }
}

// --------------------------------
// Keyboard (four octaves, C2 to C6)
// --------------------------------

public class Keyboard extends GGen {
    Pick picked;
    FlatMaterial @ keyColors[0];
    int isBlack[0];
    Button @ keys[0];
    GGen @ marks[0];
    float tints[0];
    -1 => int selected;
    -1 => int revealed;

    // While a press that started on a key is held, the key under the finger or mouse is picked
    int dragging;
    -1 => int lastPicked;

    fun static int isBlackKey(int midi) {
        midi % 12 => int pc;
        return pc == 1 || pc == 3 || pc == 6 || pc == 8 || pc == 10;
    }

    fun @construct(vec2 size, string scope) {
        0 => int whites;
        for (Notes.LOW => int m; m <= Notes.HIGH; m++) if (!isBlackKey(m)) whites++;
        size.x / whites => float white;
        white * 0.62 => float blackWidth;
        size.y * 0.62 => float blackHeight;

        0 => int column;
        for (Notes.LOW => int m; m <= Notes.HIGH; m++) {
            isBlackKey(m) => int black;
            black ? blackWidth : white => float w;
            black ? blackHeight : size.y => float h;
            -size.x / 2 + column * white + (black ? 0.0 : white / 2) => float x;
            black ? size.y / 2 - h / 2 : 0.0 => float y;

            // Key face, outline, and selection mark
            GGen key --> this;
            key.pos(@(x, y, black ? 0.02 : 0.0));
            FlatMaterial face;
            face.color(black ? Ink.pen() : Ink.paper());
            GMesh fill(new PlaneGeometry, face) --> key;
            fill.sca(@(w, h, 1));
            Sketch.box(@(w, h), 0.012, Ink.pen()) @=> GLines outline;
            outline --> key;
            outline.posZ(0.001);
            GGen mark --> key;
            Sketch.dot(w * 0.28, Ink.red()) --> mark;
            mark.pos(@(0, -h / 2 + w * 0.5, 0.002));
            mark.sca(0);

            // Hit region in front of the key
            Button hit(@(w, h)) --> key;
            hit.posZ(0.003);
            hit.inScope(scope);

            // Octave labels under each C
            if (m % 12 == 0) {
                Sketch.text(Notes.name(m), 0.13) @=> GText label;
                label --> this;
                label.pos(@(x, -size.y / 2 - 0.13, 0));
            }

            keyColors << face;
            isBlack << black;
            keys << hit;
            marks << mark;
            tints << 0;
            if (!black) column++;
        }
    }

    // Mark the selected key (MIDI number)
    fun void select(int midi) {
        if (selected >= 0) marks[selected - Notes.LOW].sca(0);
        midi => selected;
        marks[midi - Notes.LOW].sca(1);
    }

    // Color the target key green (-1 for none; shade() draws it)
    fun void reveal(int midi) { midi => revealed; }

    // The key under the cursor, black keys first since they sit on top (-1 if none)
    fun int keyUnder() {
        for (0 => int i; i < keys.size(); i++) if (isBlack[i] && keys[i].contains(@(0, 0))) return Notes.LOW + i;
        for (0 => int i; i < keys.size(); i++) if (!isBlack[i] && keys[i].contains(@(0, 0))) return Notes.LOW + i;
        return -1;
    }

    // Pick keys by pressing or sliding across them (call every frame after Button.update)
    fun void track() {
        if (!GWindow.mouseLeft()) { false => dragging; -1 => lastPicked; return; }
        if (!dragging) for (Button key : keys) if (key.isPressed) true => dragging;
        if (!dragging) return;
        keyUnder() => int midi;
        if (midi < 0 || midi == lastPicked) return;
        midi => lastPicked;
        midi => picked.value;
        true => picked.isFresh;
    }

    // Shade each key by its probability (0 to 1) and lighten it under the mouse
    fun void shade(float probability[]) {
        for (0 => int i; i < keys.size(); i++) {
            Math.sqrt(Math.clampf(probability[i], 0, 1)) => float t;
            isBlack[i] ? Ink.pen() : Ink.paper() => vec3 base;
            if (keys[i].isHovered) (isBlack[i] ? Ink.mix(base, Ink.faint(), 0.35) : Ink.hover()) => base;
            keyColors[i].color(Notes.LOW + i == revealed ? Ink.green() : Ink.mix(base, Ink.blue(), t * 0.85));
        }
    }
}

// --------------------------------
// Volume Levels (speaker icons, the loudest a starburst)
// --------------------------------

public class VolumeRow extends GGen {
    Pick picked;
    GLines @ frames[0];
    -1 => int selected;

    fun GGen speaker(int waves) {
        GGen icon;
        GLines body --> icon;
        body.positions([@(-0.16, -0.07), @(-0.08, -0.07), @(0.0, -0.15), @(0.0, 0.15), @(-0.08, 0.07), @(-0.16, 0.07), @(-0.16, -0.07)]);
        body.width(0.025);
        body.color(Ink.pen());
        for (1 => int w; w <= waves; w++) {
            vec2 arc[0];
            0.05 + w * 0.06 => float r;
            for (-3 => int s; s <= 3; s++) arc << @(r * Math.cos(s * 0.22), r * Math.sin(s * 0.22));
            GLines wave --> icon;
            wave.positions(arc);
            wave.width(0.022);
            wave.color(Ink.pen());
        }
        return icon;
    }

    fun GGen star() {
        GGen icon;
        vec2 points[0];
        for (0 => int i; i <= 16; i++) {
            (i % 2 == 0) ? 0.2 : 0.09 => float r;
            i * Math.PI / 8 => float a;
            points << @(r * Math.cos(a), r * Math.sin(a));
        }
        GLines burst --> icon;
        burst.positions(points);
        burst.width(0.025);
        burst.color(Ink.pen());
        return icon;
    }

    fun @construct(vec2 cell, string scope) {
        for (1 => int level; level <= Notes.LEVELS; level++) {
            GGen slot --> this;
            slot.posX((level - 3) * cell.x);
            Button button(@(cell.x, cell.y)) --> slot;
            button.box(Sketch.fill(cell, Ink.paper()));
            button.hoverBox(Sketch.fill(cell, Ink.hover()));
            button.pressBox(Sketch.fill(cell, Ink.press()));
            button.inScope(scope);
            button.onClick(new PickCommand(picked, level));
            Sketch.box(cell, 0.025, Ink.pen()) @=> GLines frame;
            frame --> slot;
            frame.posZ(0.01);
            (level == Notes.LEVELS ? star() : speaker(level - 1)) @=> GGen icon;
            icon --> slot;
            icon.posZ(0.01);
            frames << frame;
        }
    }

    // Outline the selected level (1 to 5) in blue
    fun void select(int level) {
        if (selected > 0) { frames[selected - 1].color(Ink.pen()); frames[selected - 1].width(0.025); }
        level => selected;
        frames[level - 1].color(Ink.blue());
        frames[level - 1].width(0.06);
    }
}

// --------------------------------
// Slider (drag along a line from 0 to 1, up to a limit)
// --------------------------------

public class Slider extends Button {
    float width;
    float value;
    1.0 => float limit;
    int moved;

    GLines usable --> this;
    GLines blocked --> this;
    GGen handle --> this;

    fun @construct(float width) {
        width => this.width;
        resize(@(width + 0.3, 0.5));
        usable.width(0.03);
        usable.color(Ink.pen());
        blocked.width(0.03);
        blocked.color(Ink.faint());
        Sketch.fill(@(0.14, 0.42), Ink.paper()) --> handle;
        Sketch.box(@(0.14, 0.42), 0.03, Ink.pen()) @=> GLines outline;
        outline --> handle;
        outline.posZ(0.001);
        handle.posZ(0.02);
        setTo(0, 1);
    }

    // Show a value and how far the slider may go
    fun void setTo(float value, float limit) {
        Math.clampf(limit, 0, 1) => this.limit;
        Math.clampf(value, 0, this.limit) => this.value;
        -width / 2 + width * this.limit => float edge;
        usable.positions([@(-width / 2, 0), @(edge, 0)]);
        blocked.positions([@(edge, 0), @(width / 2, 0)]);
        handle.posX(-width / 2 + width * this.value);
    }

    // Follow the mouse while held
    fun void follow() {
        target.cursor() => vec3 cursor;
        (cursor.x - posWorld().x) / (width * scaWorld().x) + 0.5 => float t;
        setTo(t, limit);
        true => moved;
    }

    fun void press(vec2 screen, int clicks, int shift) { true => isPressed; follow(); }
    fun void drag(vec2 screen) { if (isPressed) follow(); }
    fun void release(vec2 screen) { if (isPressed) follow(); false => isPressed; }
}

// --------------------------------
// Examples (random three-note passages from the training data, played in the background)
// --------------------------------

public class Examples {
    Voice voice;
    Dataset data;
    int isOn;
    int run;

    fun @construct() { 0.7 => voice.space.in.gain; }

    // Input 1, input 2, then the target continuation, with a rest between passages
    fun void loop(int id) {
        while (id == run) {
            data.next() @=> Example example;
            voice.sequence([example.midis[0], example.midis[1], example.targetMidi],
                           [example.levels[0], example.levels[1], example.targetLevel], 0.5::second, 0.12::second);
            if (id != run) return;
            1.4::second => now;
        }
    }

    fun void on() {
        if (isOn) return;
        true => isOn;
        spork ~ loop(++run);
    }

    fun void off() {
        if (!isOn) return;
        false => isOn;
        run++;
        voice.stop();
    }
}

// --------------------------------
// Song Toggle (play or pause the song, with a credit that drops down)
// --------------------------------

public class SongToggle extends GGen {
    Song @ song;
    Examples @ examples;
    SketchButton button("PLAY SONG", @(2.6, 0.55)) --> this;
    Pick pick;

    // The credit note; its owner connects it to the scene and it slides in from the top edge
    GGen note;
    time showUntil;
    int wasPlaying;

    fun @construct(Song song, Examples examples, string scope) {
        song @=> this.song;
        examples @=> this.examples;
        button.label.size(0.2);
        button.inScope(scope);
        button.onClick(new PickCommand(pick, 1));

        @(7.8, 0.5) => vec2 size;
        Sketch.fill(size, Ink.paper()) --> note;
        Sketch.box(size, 0.03, Ink.pen()) @=> GLines frame;
        frame --> note;
        frame.posZ(0.001);
        Sketch.text("Song generated by Suno v6-mini, a well-trained neural network.", 0.18) @=> GText credit;
        credit --> note;
        credit.posZ(0.002);
        note.pos(@(0, 20, 0.5));

        if (!song.loaded) {
            button.label.text("SONG UNAVAILABLE");
            button.disabled(true);
        }
    }

    // Call every frame while the toggle's scene runs
    fun void track() {
        if (pick.take()) song.toggle();
        button.label.text(song.isPlaying ? "PAUSE SONG" : "PLAY SONG");

        // Example passages fill the silence whenever the song is not playing
        if (song.isPlaying) examples.off(); else examples.on();

        // Drop the credit down for a few seconds each time the song starts
        if (song.isPlaying && !wasPlaying) now + 4::second => showUntil;
        song.isPlaying => wasPlaying;
        GG.camera().viewSize() / 2 => float top;
        (song.isPlaying && now < showUntil) ? top - 0.4 : top + 0.6 => float target;
        if (note.posY() > top + 0.6) top + 0.6 => note.posY;
        note.posY(note.posY() + (target - note.posY()) * Math.min(1, GG.dt() * 8));
    }

    // Leaving the screen: fade the song and stop the examples
    fun void leave() {
        song.fadeOut(0.6::second);
        examples.off();
    }
}
