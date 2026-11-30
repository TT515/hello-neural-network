@import "ui.ck"
@import "controls.ck"
@import "typing.ck"

// --------------------------------
// Name Scene (before the instructions; names the leaderboard's rows)
// --------------------------------

public class NameScene extends StackScene {
    16 => int MAX_LENGTH;
    "WHAT IS YOUR NAME?" => string QUESTION;

    Typing @ typing;
    string playerName;
    GText title;
    GText shown;
    SketchButton type("TYPE NAME", @(2.8, 0.65)) --> root;
    SketchButton next("CONTINUE", @(2.8, 0.65)) --> root;
    Pick typePick;

    fun @construct(Typing typing) {
        super.init("name");
        typing @=> this.typing;

        Sketch.text(QUESTION, 0.5) @=> title;
        title --> root;
        title.pos(@(0, 1.7, 0));

        Sketch.box(@(6.4, 1.0), 0.04, Ink.pen()) --> root;
        Sketch.text("", 0.45) @=> shown;
        shown --> root;
        shown.posZ(0.01);

        type.pos(@(-1.6, -1.25, 0));
        type.inScope("name");
        type.onClick(new PickCommand(typePick, 1));
        next.pos(@(1.6, -1.25, 0));
        next.inScope("name");
        show();
    }

    // Forget the name (the next player starts here)
    fun void reset() {
        "" => playerName;
        show();
    }

    fun void show() {
        shown.text(playerName == "" ? "..." : playerName);
        shown.color(playerName == "" ? Ink.faint() : Ink.pen());
        next.disabled(playerName == "");
    }

    fun void askName() {
        Typing.trim(typing.ask(QUESTION)) => string typed;
        if (typed.length() > MAX_LENGTH) typed.substring(0, MAX_LENGTH) => typed;
        if (typed != "") typed.upper() => playerName;
        show();
    }

    // Open the text box as soon as the screen appears
    fun void enter() { if (playerName == "") spork ~ askName(); }

    fun void update() { if (typePick.take()) spork ~ askName(); }
}
