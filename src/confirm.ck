@import "ui.ck"
@import "controls.ck"

// --------------------------------
// Dialog Scene (a pop-up over the current screen)
// --------------------------------

// A message with BACK and, optionally, an action button; the screen underneath stays
// visible but paused. confirmed is true if the action was chosen.
public class DialogScene extends StackScene {
    StackPanel dim(@(40, 40), Ink.pen(), 0.35) --> root;
    @(8.6, 4.0) => vec2 cardSize;
    GText message;
    SketchButton back("BACK", @(2.6, 0.62)) --> root;
    SketchButton action("OK", @(2.6, 0.62)) --> root;
    Pick pick;
    int confirmed;
    Event chosen;

    fun @construct(string name) {
        super.init(name);
        true => isTransparent;
        root.posZ(2);

        GGen card --> root;
        card.posZ(0.1);
        Sketch.fill(cardSize, Ink.paper()) --> card;
        Sketch.box(cardSize, 0.04, Ink.pen()) @=> GLines frame;
        frame --> card;
        frame.posZ(0.01);

        Sketch.text("", 0.25) @=> message;
        message --> root;
        message.maxWidth(cardSize.x - 0.9);
        message.align(0);
        message.controlPoints(@(0.5, 1));
        message.pos(@(0, cardSize.y / 2 - 0.4, 0.2));

        back.inScope(name);
        action.inScope(name);
        back.onClick(new PickCommand(pick, 0));
        action.onClick(new PickCommand(pick, 1));
    }

    // Set the message and buttons ("" for no action button) before showing the scene
    fun void set(string text, string backLabel, string actionLabel) {
        message.text(text);
        back.label.text(backLabel);
        -cardSize.y / 2 + 0.65 => float y;
        if (actionLabel == "") {
            if (action.parent() == root) action --< root;
            back.pos(@(0, y, 0.2));
            return;
        }
        if (action.parent() != root) action --> root;
        action.label.text(actionLabel);
        back.pos(@(-1.7, y, 0.2));
        action.pos(@(1.7, y, 0.2));
    }

    fun void update() {
        if (!pick.take()) return;
        pick.value => confirmed;
        chosen.broadcast();
    }
}
