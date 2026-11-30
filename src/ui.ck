@import "chodash/packages/button/index.ck"
@import "chodash/packages/stack/index.ck"

// --------------------------------
// Palette (pen on paper, like the sketches)
// --------------------------------

public class Ink {
    fun static vec3 paper() { return Color.linear(Color.hex(0xf4f1ea)); }
    fun static vec3 pen() { return Color.linear(Color.hex(0x1d1d1f)); }
    fun static vec3 faint() { return Color.linear(Color.hex(0xc9c4b8)); }
    fun static vec3 hover() { return Color.linear(Color.hex(0xe4ded0)); }
    fun static vec3 press() { return Color.linear(Color.hex(0xd3cbb8)); }
    fun static vec3 blue() { return Color.linear(Color.hex(0x2f55c8)); }
    fun static vec3 red() { return Color.linear(Color.hex(0xc8372f)); }
    fun static vec3 green() { return Color.linear(Color.hex(0x2e8b57)); }

    // Blend from one color to another by an amount (0 to 1)
    fun static vec3 mix(vec3 from, vec3 to, float amount) {
        Math.clampf(amount, 0, 1) => float t;
        return from + (to - from) * t;
    }
}

// --------------------------------
// Drawing Helpers
// --------------------------------

public class Sketch {

    // A straight pen stroke between two points
    fun static GLines line(vec2 a, vec2 b, float width, vec3 color) {
        GLines stroke;
        stroke.positions([a, b]);
        stroke.width(width);
        stroke.color(color);
        return stroke;
    }

    // A rectangle outline centered on the origin
    fun static GLines box(vec2 size, float width, vec3 color) {
        size.x / 2 => float x;
        size.y / 2 => float y;
        GLines stroke;
        stroke.positions([@(-x, -y), @(x, -y), @(x, y), @(-x, y), @(-x, -y)]);
        stroke.width(width);
        stroke.color(color);
        return stroke;
    }

    // A filled rectangle centered on the origin
    fun static GMesh fill(vec2 size, vec3 color) {
        FlatMaterial material;
        material.color(color);
        GMesh mesh(new PlaneGeometry, material);
        mesh.sca(@(size.x, size.y, 1));
        return mesh;
    }

    // A filled circle
    fun static GMesh dot(float radius, vec3 color) {
        FlatMaterial material;
        material.color(color);
        GMesh mesh(new CircleGeometry, material);
        mesh.sca(radius);
        return mesh;
    }

    // A circle outline (a node of the network)
    fun static GGen ring(float radius, float width, vec3 color) {
        GGen node;
        dot(radius, color) --> node;
        dot(radius - width, Ink.paper()) @=> GMesh inner;
        inner --> node;
        inner.posZ(0.001);
        return node;
    }

    // Pen-colored text in the game's font
    fun static GText text(string message, float size) {
        GText label;
        label.font("chugl:cousine-regular");
        label.text(message);
        label.size(size);
        label.color(Ink.pen());
        return label;
    }
}

// --------------------------------
// Buttons
// --------------------------------

// A hand-drawn box with a label, shaded while hovered and pressed
public class SketchButton extends Button {
    GText label --> this;

    fun GGen look(vec2 size, vec3 shade) {
        GGen panel;
        Sketch.fill(size, shade) --> panel;
        Sketch.box(size, 0.035, Ink.pen()) @=> GLines outline;
        outline --> panel;
        outline.posZ(0.001);
        return panel;
    }

    fun @construct(string name, vec2 size) {
        resize(size);
        box(look(size, Ink.paper()));
        hoverBox(look(size, Ink.hover()));
        pressBox(look(size, Ink.press()));
        label.text(name);
        label.font("chugl:cousine-regular");
        label.size(0.28);
        label.color(Ink.pen());
        label.posZ(0.01);
    }
}
