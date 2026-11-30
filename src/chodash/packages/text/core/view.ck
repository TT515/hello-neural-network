@import "../../../core/utils.ck"
@import "metrics.ck"
@import "editor.ck"

@doc "A TextView draws the text, cursor, selection, and box of a field"
public class TextView extends GGen {

    // ----------------------------------
    // Style Constants
    // ----------------------------------

    // Widths in em
    @doc "(hidden)"
    0.08 => static float CARET_WIDTH;

    @doc "(hidden)"
    0.08 => static float BORDER_WIDTH;

    @doc "(hidden)"
    0.5 => static float SELECTION_ALPHA;

    @doc "(hidden)"
    0.4 => static float PLACEHOLDER_ALPHA;

    // Width of the arrow, and of the space it takes at the right of the box, in em
    @doc "(hidden)"
    0.4 => static float ARROW_WIDTH;

    @doc "(hidden)"
    0.8 => static float ARROW_SPACE;

    // Depth between the parts (the cursor is in front, the box behind)
    @doc "(hidden)"
    0.001 => static float LAYER;

    // ----------------------------------
    // Field
    // ----------------------------------

    @doc "The editor whose text is drawn"
    TextEditor @ editor;

    @doc "The width of the text area"
    4.0 => float width;

    @doc "The faded text shown while the field is empty"
    string placeholder;

    // Whether the cursor and selection show while focused (buttons hide them)
    @doc "(hidden)"
    true => int hasCursor;

    // Whether an arrow shows at the right of the box, and whether it points up (for dropdowns and collapsibles)
    @doc "(hidden)"
    int hasArrow;

    @doc "(hidden)"
    int isArrowUp;

    // Fades the text and built-in box (for disabled buttons)
    @doc "(hidden)"
    1.0 => float fade;

    // ----------------------------------
    // Text Style
    // ----------------------------------

    @doc "The metrics of the font"
    TextMetrics @ metrics;

    @doc "The size of the text"
    0.25 => float size;

    @doc "The height of a line in em, the same for every font"
    1.25 => float lineHeight;

    @doc "Where the text sits in its width (0 = left, 0.5 = center, 1 = right)"
    0.0 => float align;

    @doc "The color of the text and cursor"
    vec3 color;

    @doc "The alpha of the text"
    1.0 => float alpha;

    @doc "The color of the selection"
    vec3 selectionColor;

    // ----------------------------------
    // Box Style
    // ----------------------------------

    @doc "Whether a box is drawn behind the text"
    int hasBox;

    @doc "The color of the box"
    vec3 boxColor;

    @doc "The color of the box's border while focused"
    vec3 focusColor;

    @doc "The space between the text and the edge of the box in em"
    0.25 => float padding;

    @doc "The radius of the box's corners in em (0 for square)"
    0.25 => float radius;

    // ----------------------------------
    // Parts
    // ----------------------------------

    @doc "(hidden)"
    GText label;

    @doc "(hidden)"
    GMesh caret;

    @doc "(hidden)"
    GMesh highlight;

    // The built-in box, and the box in use (the built-in one or any GGen)
    @doc "(hidden)"
    GMesh defaultBox;

    @doc "(hidden)"
    GGen @ box;

    @doc "(hidden)"
    GMesh border;

    @doc "(hidden)"
    GMesh arrow;

    // ----------------------------------
    // Materials
    // ----------------------------------

    @doc "(hidden)"
    PlaneGeometry plane;

    // Shapes of the built-in box and border while rounded
    @doc "(hidden)"
    PolygonGeometry boxShape;

    @doc "(hidden)"
    PolygonGeometry borderShape;

    @doc "(hidden)"
    PolygonGeometry arrowShape;

    @doc "(hidden)"
    FlatMaterial caretMaterial;

    @doc "(hidden)"
    FlatMaterial highlightMaterial;

    @doc "(hidden)"
    FlatMaterial boxMaterial;

    @doc "(hidden)"
    FlatMaterial borderMaterial;

    @doc "(hidden)"
    FlatMaterial arrowMaterial;

    // ----------------------------------
    // Scroll and Blink State
    // ----------------------------------

    // First visible character
    @doc "(hidden)"
    int scroll;

    // Time since the cursor last moved
    @doc "(hidden)"
    dur blinkTime;

    // ----------------------------------
    // Setup
    // ----------------------------------

    @doc "Construct a view in the default font and colors"
    fun @construct() {
        Color.linear(Color.hex(0xffffff)) => color;
        Color.linear(Color.hex(0x0967d2)) => selectionColor => focusColor;
        Color.linear(Color.hex(0x1e2227)) => boxColor;
        label.controlPoints(@(0, 0));
        label --> this;
        font("");
        setup(caret, caretMaterial);
        setup(highlight, highlightMaterial);
        setup(defaultBox, boxMaterial);
        setup(border, borderMaterial);
        arrowShape.build([@(0, -0.25), @(0.5, 0.25), @(-0.5, 0.25)]);
        arrow.geo(arrowShape);
        arrow.mat(arrowMaterial);
        highlightMaterial.transparent(true);
        defaultBox @=> box;
    }

    @doc "Set the font (a built-in name or a .ttf path)"
    fun void font(string name) {
        TextMetrics.get(name) @=> metrics;
        label.font(metrics.path);
    }

    @doc "Use any GGen as the box (null for the built-in box)"
    fun void setBox(GGen ggen) {
        show(box, false);
        if (ggen == null) defaultBox @=> box;
        else ggen @=> box;
    }

    @doc "(hidden)"
    fun void setup(GMesh mesh, FlatMaterial material) {
        mesh.geo(plane);
        mesh.mat(material);
    }

    // ----------------------------------
    // Drawing
    // ----------------------------------

    @doc "Draw the field (with the cursor and selection while focused)"
    fun void draw(int isFocused) {
        fitScroll();
        drawText();
        drawCursor(isFocused);
        drawSelection(isFocused);
        drawBox(isFocused);
        drawArrow();
    }

    @doc "Blink the cursor"
    fun void blink(dur elapsed, dur rate, int isFocused) {
        elapsed +=> blinkTime;
        show(caret, isFocused && hasCursor && ((blinkTime / rate) $ int) % 2 == 0);
    }

    // Place the visible text by the bottom-left corner of its shapes
    @doc "(hidden)"
    fun void drawText() {
        visibleText() => string visible;
        0.0 => float pen;
        0.0 => float left;
        0.0 => float bottom;
        false => int hasShape;
        for (0 => int i; i < visible.length(); i++) {
            visible.charAt(i) => int character;
            if (character != ' ') {
                metrics.characterCorner(character) * size => vec2 corner;
                if (!hasShape || pen + corner.x < left) pen + corner.x => left;
                if (!hasShape || corner.y < bottom) corner.y => bottom;
                true => hasShape;
            }
            metrics.characterWidth(character) * size +=> pen;
        }
        label.text(hasShape ? visible : "");
        label.size(size);
        (editor.text.length() == 0 ? Math.max(0, width - pen) * align : offset()) +=> left;
        label.pos(@(left, baseline() + bottom, 0));
        label.color(color);
        label.alpha((editor.text.length() == 0 ? alpha * PLACEHOLDER_ALPHA : alpha) * fade);
    }

    @doc "(hidden)"
    fun void drawCursor(int isFocused) {
        caretMaterial.color(color);
        caret.sca(@(CARET_WIDTH * size, 2 * lineHalfHeight(), 1));
        caret.pos(@(positionX(editor.cursor), 0, LAYER));
        0::second => blinkTime;
        show(caret, isFocused && hasCursor);
    }

    @doc "(hidden)"
    fun void drawSelection(int isFocused) {
        positionX(editor.selectionStart()) => float from;
        Math.min(positionX(editor.selectionEnd()), width) => float to;
        highlightMaterial.color(selectionColor);
        highlightMaterial.alpha(SELECTION_ALPHA);
        highlight.sca(@(to - from, 2 * lineHalfHeight(), 1));
        highlight.pos(@((from + to) / 2, 0, -LAYER));
        show(highlight, isFocused && hasCursor && editor.cursor != editor.anchor);
    }

    @doc "(hidden)"
    fun void drawBox(int isFocused) {
        padding * size => float space;
        BORDER_WIDTH * size => float thickness;
        boxMaterial.color(boxColor);
        boxMaterial.alpha(fade);
        boxMaterial.transparent(fade < 1);
        @(width + arrowSpace() + 2 * space, 2 * boxHalfHeight()) => vec2 boxSize;
        if (box == defaultBox) shape(defaultBox, boxShape, boxSize, radius * size);
        else box.sca(@(boxSize.x, boxSize.y, 1));
        box.pos(@((width + arrowSpace()) / 2, 0, -2 * LAYER));
        show(box, hasBox);
        borderMaterial.color(focusColor);
        shape(border, borderShape, boxSize + @(2, 2) * thickness, radius > 0 ? radius * size + thickness : 0.0);
        border.pos(@((width + arrowSpace()) / 2, 0, -3 * LAYER));
        show(border, hasBox && isFocused && box == defaultBox);
    }

    // Point the arrow down, or up while open
    @doc "(hidden)"
    fun void drawArrow() {
        arrowMaterial.color(color);
        arrowMaterial.alpha(alpha * fade);
        arrowMaterial.transparent(alpha * fade < 1);
        arrow.sca(@(ARROW_WIDTH * size, ARROW_WIDTH * size, 1));
        arrow.pos(@(width + arrowSpace() / 2, 0, LAYER));
        arrow.rotZ(isArrowUp ? Math.PI : 0.0);
        show(arrow, hasArrow);
    }

    // Room for the arrow at the right of the box
    @doc "(hidden)"
    fun float arrowSpace() { return hasArrow ? ARROW_SPACE * size : 0.0; }

    // Give a mesh a rectangle of a size, rounded by a radius (a scaled plane while square)
    @doc "(hidden)"
    fun void shape(GMesh mesh, PolygonGeometry polygon, vec2 shapeSize, float cornerRadius) {
        if (cornerRadius <= 0) {
            mesh.geo(plane);
            mesh.sca(@(shapeSize.x, shapeSize.y, 1));
            return;
        }
        polygon.build(ChodashUtils.roundedRectangle(shapeSize, cornerRadius));
        mesh.geo(polygon);
        mesh.sca(1);
    }

    @doc "(hidden)"
    fun void show(GGen part, int on) {
        if (on && part.parent() != this) part --> this;
        if (!on && part.parent() == this) part --< this;
    }

    // ----------------------------------
    // Lines
    // ----------------------------------

    // Capitals are centered on the field, with the baseline below them
    @doc "(hidden)"
    fun float baseline() { return -metrics.capHeight / 2 * size; }

    // Lines are centered on the capitals too
    @doc "(hidden)"
    fun float lineHalfHeight() { return lineHeight / 2 * size; }

    @doc "(hidden)"
    fun float boxHalfHeight() { return lineHalfHeight() + padding * size; }

    // ----------------------------------
    // Characters
    // ----------------------------------

    // Asterisks while masked
    @doc "(hidden)"
    fun int shownCharacter(int index) { return editor.isMasked ? '*' : editor.text.charAt(index); }

    @doc "(hidden)"
    fun float widthBetween(int from, int to) {
        0.0 => float total;
        for (from => int i; i < to; i++) metrics.characterWidth(shownCharacter(i)) * size +=> total;
        return total;
    }

    // Where a position is in the text area
    @doc "(hidden)"
    fun float positionX(int index) { return (index < scroll ? 0.0 : widthBetween(scroll, index)) + offset(); }

    // How far aligned text moves right (only while all of it fits)
    @doc "(hidden)"
    fun float offset() {
        if (scroll > 0) return 0.0;
        widthBetween(0, editor.text.length()) => float textWidth;
        if (textWidth > width) return 0.0;
        return (width - textWidth) * align;
    }

    // The characters that fit, from the first visible one (or the placeholder while empty)
    @doc "(hidden)"
    fun string visibleText() {
        editor.text.length() == 0 => int isEmpty;
        "" => string visible;
        0.0 => float total;
        for ((isEmpty ? 0 : scroll) => int i; i < (isEmpty ? placeholder.length() : editor.text.length()); i++) {
            (isEmpty ? placeholder.charAt(i) : shownCharacter(i)) => int character;
            metrics.characterWidth(character) * size => float characterWidth;
            if (total + characterWidth > width && visible.length() > 0) break;
            " " => string next;
            next.setCharAt(0, character);
            next +=> visible;
            characterWidth +=> total;
        }
        return visible;
    }

    // ----------------------------------
    // Scrolling
    // ----------------------------------

    // Keep the cursor in view, showing as much text as fits
    @doc "(hidden)"
    fun void fitScroll() {
        (Math.min(scroll, editor.cursor) $ int) => scroll;
        while (scroll < editor.cursor && positionX(editor.cursor) > width) scroll++;
        while (scroll > 0 && widthBetween(scroll - 1, editor.text.length()) <= width) scroll--;
    }

    // ----------------------------------
    // Clicks
    // ----------------------------------

    @doc "Return true if a point in the field's space is on the field (or its box)"
    fun int contains(vec3 point) {
        padding * size => float space;
        return point.x >= -space && point.x <= width + arrowSpace() + space && Math.fabs(point.y) <= boxHalfHeight();
    }

    @doc "Return the position nearest an x in the field's space"
    fun int indexAt(float x) {
        offset() -=> x;
        0.0 => float pen;
        for (scroll => int i; i < editor.text.length(); i++) {
            metrics.characterWidth(shownCharacter(i)) * size => float characterWidth;
            if (x < pen + characterWidth / 2) return i;
            characterWidth +=> pen;
        }
        return editor.text.length();
    }
}
