@import "ui.ck"

// --------------------------------
// Instructions Scene
// --------------------------------

// A boxed briefing like the instructions sketch, with Continue in its corner
public class InstructionsScene extends StackScene {
    @(9, 3.8) => vec2 cardSize;
    Sketch.box(cardSize, 0.04, Ink.pen()) @=> GLines card;
    GText message;
    SketchButton next("CONTINUE", @(2.4, 0.7)) --> root;

    fun @construct(string name, string text) {
        super.init(name);
        card --> root;

        Sketch.text(text, 0.36) @=> message;
        message --> root;
        message.maxWidth(cardSize.x - 1.0);
        message.align(0);
        message.controlPoints(@(0.5, 1));
        message.pos(@(0, cardSize.y / 2 - 0.5, 0.01));

        next.pos(@(cardSize.x / 2 - 1.2, -cardSize.y / 2 + 0.35, 0.1));
        next.inScope(name);
    }
}
