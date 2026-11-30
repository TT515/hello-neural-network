@import "ui.ck"
@import "audio.ck"
@import "controls.ck"

// --------------------------------
// Background Network
// --------------------------------

// The network from the entrance-background sketch: two notes in, five probabilities out
public class NetworkDrawing extends GGen {
    [4, 6, 7, 5] @=> int hidden[];
    ["0.01", "0.00", "0.84", "0.09", "0.05"] @=> string outputs[];

    fun @construct(vec2 size) {
        size.x / 2 => float left;
        size.y / 2 => float top;
        0.006 => float edgeWidth;

        // Input: a staff with the two given notes
        @(-left + 0.35, 0) => vec2 inputAt;
        GGen input --> this;
        input.pos(@(inputAt.x, inputAt.y, 0));
        Sketch.box(@(0.5, 1.1), 0.02, Ink.faint()) --> input;
        for (0 => int i; i < 5; i++) {
            Sketch.line(@(-0.25, -0.4 + i * 0.2), @(0.25, -0.4 + i * 0.2), 0.01, Ink.faint()) --> input;
        }
        for (0 => int i; i < 2; i++) {
            FlatMaterial material;
            material.color(Ink.faint());
            GMesh head(new CircleGeometry, material) --> input;
            head.sca(@(0.08, 0.06, 1));
            head.pos(@(-0.1 + i * 0.2, -0.1 + i * 0.3, 0.01));
        }

        // Node positions, layer by layer (input is a single point, output is the probability column)
        hidden.size() + 2 => int layers;
        vec2 nodes[layers][0];
        nodes[0] << @(inputAt.x + 0.25, inputAt.y);
        (2 * left - 1.4) / (layers - 1) => float spacing;
        for (0 => int l; l < hidden.size(); l++) {
            -left + 0.6 + (l + 1) * spacing => float x;
            (size.y - 0.9) / Math.max(1, hidden[l] - 1) => float gap;
            for (0 => int n; n < hidden[l]; n++) {
                nodes[l + 1] << @(x, top - 0.45 - n * gap + (l % 2) * 0.15);
            }
        }
        left - 0.45 => float outputX;
        0.5 => float cell;
        for (0 => int n; n < outputs.size(); n++) {
            nodes[layers - 1] << @(outputX - 0.3, (2 - n) * cell);
        }

        // Every node connects to every node in the next layer
        for (0 => int l; l < layers - 1; l++) {
            for (vec2 a : nodes[l]) {
                for (vec2 b : nodes[l + 1]) Sketch.line(a, b, edgeWidth, Ink.faint()) --> this;
            }
        }

        // Hidden nodes drawn over the edges
        for (1 => int l; l < layers - 1; l++) {
            for (vec2 p : nodes[l]) {
                Sketch.ring(0.11, 0.02, Ink.faint()) @=> GGen node;
                node --> this;
                node.pos(@(p.x, p.y, 0.01));
            }
        }

        // Output probabilities
        for (0 => int n; n < outputs.size(); n++) {
            GGen box --> this;
            box.pos(@(outputX, (2 - n) * cell, 0.01));
            Sketch.fill(@(0.6, cell), Ink.paper()) --> box;
            Sketch.box(@(0.6, cell), 0.02, Ink.faint()) --> box;
            GText label --> box;
            label.text(outputs[n]);
            label.font("chugl:cousine-regular");
            label.size(0.18);
            label.color(Ink.faint());
            label.posZ(0.01);
        }
    }
}

// --------------------------------
// Entrance Scene
// --------------------------------

public class EntranceScene extends StackScene {
    NetworkDrawing network(@(10.4, 5.4)) --> root;
    GText title --> root;
    SketchButton start("START", @(2.6, 0.75)) --> root;

    // The song waits for the toggle, and fades out once the player moves on
    SongToggle @ songToggle;
    SketchButton acknowledgements("ACKNOWLEDGEMENTS", @(2.6, 0.55)) --> root;

    fun @construct() {
        super.init("entrance");
        title.text("HELLO,\nNEURAL NETWORK");
        title.font("chugl:cousine-regular");
        title.size(0.62);
        title.color(Ink.pen());
        title.maxWidth(7);
        title.align(1);
        title.pos(@(0, 1.25, 0.1));

        start.pos(@(0, -1.35, 0.1));
        start.inScope("entrance");

        acknowledgements.label.size(0.2);
        acknowledgements.pos(@(1.45, -2.35, 0.1));
        acknowledgements.inScope("entrance");

    }

    // Add the song toggle (the song is shared with other screens)
    fun void useSong(Song song, Examples examples) {
        new SongToggle(song, examples, "entrance") @=> songToggle;
        songToggle --> root;
        songToggle.pos(@(-1.45, -2.35, 0.1));
        songToggle.note --> root;
    }

    fun void update() { if (songToggle != null) songToggle.track(); }

    fun void exit() { if (songToggle != null) songToggle.leave(); }
}
