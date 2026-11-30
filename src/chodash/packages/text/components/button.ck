@import "field.ck"

@doc "A TextButton is a Button with a text label, styled like a TextField (disabled fades it)"
public class TextButton extends TextField {

    // ----------------------------------
    // Button Colors
    // ----------------------------------

    // Colors of the built-in box while idle, hovered, and pressed
    @doc "(hidden)"
    vec3 idleColor;

    @doc "(hidden)"
    vec3 hoveredColor;

    @doc "(hidden)"
    vec3 pressedColor;

    // ----------------------------------
    // Construction
    // ----------------------------------

    @doc "Construct a button (default = 2 units wide)"
    fun @construct() { this(2.0, ""); }

    @doc "Construct a button of a width with a label"
    fun @construct(float width, string label) {
        Color.linear(Color.hex(0x0967d2)) => idleColor;
        Color.linear(Color.hex(0x2186eb)) => hoveredColor;
        Color.linear(Color.hex(0x0552b5)) => pressedColor;
        Color.linear(Color.hex(0x7cc4fa)) => view.focusColor;
        false => view.hasCursor;
        width => view.width;
        text(label).align(0.5).showBox(true);
    }

    // ----------------------------------
    // Style
    // ----------------------------------

    @doc "Set the color of the built-in box"
    fun TextField boxColor(vec3 value) { value => idleColor; draw(); return this; }

    @doc "Set the color of the built-in box while the mouse is over the button"
    fun TextButton hoverColor(vec3 value) { value => hoveredColor; draw(); return this; }

    @doc "Set the color of the built-in box while the button is held down"
    fun TextButton pressColor(vec3 value) { value => pressedColor; draw(); return this; }

    // ----------------------------------
    // Drawing and Mouse (called by Button)
    // ----------------------------------

    // Color the built-in box by state
    @doc "(hidden)"
    fun void draw() {
        (isPressed ? pressedColor : (isHovered ? hoveredColor : idleColor)) => view.boxColor;
        super.draw();
    }

    // Press without taking the keyboard (only Tab focuses buttons)
    @doc "(hidden)"
    fun void press(vec2 screen, int clicks, int shift) { true => isPressed; draw(); }

    @doc "(hidden)"
    fun void drag(vec2 screen) {}

    @doc "(hidden)"
    fun int takesTyping() { return false; }

    @doc "(hidden)"
    fun void tabIn() {}
}
