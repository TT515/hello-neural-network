@import "button.ck"

@doc "A TextCollapsible is a button that shows or hides any GGen below it"
public class TextCollapsible extends TextButton {

    // ----------------------------------
    // Collapsible State
    // ----------------------------------

    @doc "Whether the content is showing"
    int isOpen;

    // Holds the content at the bottom-left corner of the box
    @doc "(hidden)"
    GGen @ anchor;

    @doc "(hidden)"
    GGen @ shown;

    // ----------------------------------
    // Construction
    // ----------------------------------

    @doc "Construct a collapsible (default = 3 units wide)"
    fun @construct() { this(3.0, ""); }

    @doc "Construct a collapsible of a width with a label"
    fun @construct(float width, string label) {
        Color.linear(Color.hex(0x1e2227)) => idleColor;
        Color.linear(Color.hex(0x2b3138)) => hoveredColor;
        Color.linear(Color.hex(0x16191d)) => pressedColor;
        new GGen @=> anchor;
        true => view.hasArrow;
        width => view.width;
        text(label).align(0);
    }

    // ----------------------------------
    // Content
    // ----------------------------------

    @doc "Set the GGen shown below the box while open (placed from the box's bottom-left corner)"
    fun TextCollapsible content(GGen ggen) {
        if (shown != null && shown.parent() == anchor) shown --< anchor;
        ggen @=> shown;
        if (ggen != null) ggen --> anchor;
        return this;
    }

    @doc "Show the content"
    fun void open() { true => isOpen; true => view.isArrowUp; draw(); }

    @doc "Hide the content"
    fun void close() { false => isOpen; false => view.isArrowUp; draw(); }

    @doc "Open or close the content and run/broadcast any events"
    fun void click() {
        if (isDisabled) return;
        if (isOpen) close();
        else open();
        super.click();
    }

    // ----------------------------------
    // Drawing (called by Button)
    // ----------------------------------

    // Hang the content below the box while open (there is no anchor yet while the button is built)
    @doc "(hidden)"
    fun void draw() {
        super.draw();
        if (anchor == null) return;
        anchor.pos(@(-view.padding * view.size, -view.boxHalfHeight(), 0));
        view.show(anchor, isOpen);
    }
}
