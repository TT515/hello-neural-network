@import "ui.ck"

// --------------------------------
// Stage Title Scene
// --------------------------------

// A full-screen stage title (Training, Testing) that moves on by itself or on a click
public class StageScene extends StackScene {
    2.5::second => dur hold;
    StackScene @ following;
    time shownAt;
    GText title --> root;
    Button skip(@(40, 40)) --> root;

    fun @construct(string name, string heading) {
        super.init(name);
        title.font("chugl:cousine-regular");
        title.text(heading);
        title.size(1.0);
        title.color(Ink.pen());
        title.maxWidth(9);
        title.align(1);
        skip.inScope(name);
    }

    // The screen to show once the title has been up long enough
    fun void then(StackScene scene) {
        scene @=> following;
        skip.onClick(new StackReplaceCommand(scene));
    }

    fun void enter() { now => shownAt; }

    fun void update() {
        if (following != null && now - shownAt >= hold) Stack.replace(following);
    }
}
