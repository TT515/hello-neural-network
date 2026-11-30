@import "../../../core/index.ck"
@import "../../button/index.ck"
@import "../core/editor.ck"
@import "../core/view.ck"

@doc "A TextField (extending Button!) is a single-line text field (click to type, select, copy, and paste)"
public class TextField extends Button {

    // ----------------------------------
    // Style Constants
    // ----------------------------------

    @doc "(hidden)"
    0.4 => static float DISABLED_ALPHA;

    // ----------------------------------
    // Parts
    // ----------------------------------

    @doc "(hidden)"
    TextEditor editor;

    @doc "(hidden)"
    TextView view;

    // Clicks in a row of the last press (dragging selects only after one)
    @doc "(hidden)"
    int pressClicks;

    // ----------------------------------
    // Construction
    // ----------------------------------

    @doc "Construct a field (default = 4 units wide)"
    fun @construct() { this(4.0); }

    @doc "Construct a field of a width"
    fun @construct(float width) { this(width, ""); }

    @doc "Construct a field of a width with some text"
    fun @construct(float width, string value) {
        editor @=> view.editor;
        width => view.width;
        view --> this;
        editor.set(value);
        draw();
    }

    // ----------------------------------
    // Content
    // ----------------------------------

    @doc "Return the text"
    fun string text() { return editor.text; }

    @doc "Set the text and clear the undo history"
    fun TextField text(string value) { editor.set(value); draw(); return this; }

    @doc "Show placeholder text while the field is empty"
    fun TextField placeholder(string value) { editor.clean(value) => view.placeholder; draw(); return this; }

    @doc "Limit the number of characters (0 for no limit)"
    fun TextField maxLength(int count) {
        Math.max(0, count) $ int => editor.maxLength;
        editor.limit(editor.text) => editor.text;
        editor.select(editor.anchor, editor.cursor);
        draw();
        return this;
    }

    @doc "Return the width of the text area"
    fun float width() { return view.width; }

    @doc "Set the width of the text area"
    fun TextField width(float value) { Math.max(0.01, value) => view.width; draw(); return this; }

    // ----------------------------------
    // Style
    // ----------------------------------

    @doc "Set the font (a built-in name or a .ttf path)"
    fun TextField font(string name) { view.font(name); draw(); return this; }

    @doc "Set the size of the text"
    fun TextField size(float value) { Math.max(0.001, value) => view.size; draw(); return this; }

    @doc "Set the height of a line in em, the same for every font (default = 1.25)"
    fun TextField lineHeight(float value) { Math.max(0, value) => view.lineHeight; draw(); return this; }

    @doc "Align the text in its width (0 = left, 0.5 = center, 1 = right)"
    fun TextField align(float value) { value => view.align; draw(); return this; }

    @doc "Set the color of the text and cursor"
    fun TextField color(vec3 value) { value => view.color; draw(); return this; }

    @doc "Set the alpha of the text"
    fun TextField alpha(float value) { value => view.alpha; draw(); return this; }

    @doc "Set the color of the selection"
    fun TextField selectionColor(vec3 value) { value => view.selectionColor; draw(); return this; }

    @doc "Show or hide the box behind the field"
    fun TextField showBox(int on) { on => view.hasBox; draw(); return this; }

    @doc "Set the color of the built-in box"
    fun TextField boxColor(vec3 value) { value => view.boxColor; draw(); return this; }

    @doc "Set the color of the built-in box's border while the field has the keyboard"
    fun TextField focusColor(vec3 value) { value => view.focusColor; draw(); return this; }

    @doc "Use any GGen as the box, fit behind the text (null for the built-in box)"
    fun Button box(GGen ggen) {
        ggen @=> idleLook;
        if (ggen != null) true => view.hasBox;
        draw();
        return this;
    }

    @doc "Set the space between the text and the edge of the box in em"
    fun TextField padding(float value) { Math.max(0, value) => view.padding; draw(); return this; }

    @doc "Round the corners of the built-in box by a radius in em (0 for square, default = 0.25)"
    fun TextField round(float value) { Math.max(0, value) => view.radius; draw(); return this; }

    // ----------------------------------
    // Behavior
    // ----------------------------------

    @doc "Whether the field only shows its text (no clicking or typing)"
    int isDisplayOnly;

    @doc "(hidden)"
    Chommand @ submitCommand;

    @doc "(hidden)"
    Chommand @ changeCommand;

    // ----------------------------------
    // Events
    // ----------------------------------

    @doc "The event broadcast when the field is submitted"
    Event submitted;

    @doc "The event broadcast whenever the text changes"
    Event changed;

    // ----------------------------------
    // Behavior
    // ----------------------------------

    @doc "Hide the text behind asterisks (and turn off copy/cut)"
    fun TextField masked(int on) { on => editor.isMasked; draw(); return this; }

    @doc "Only show the text, with no clicking or typing (e.g. for labels)"
    fun TextField displayOnly(int on) {
        on => isDisplayOnly;
        if (on) blur();
        draw();
        return this;
    }

    @doc "Run a command when the field is submitted"
    fun TextField onSubmit(Chommand command) { command @=> submitCommand; return this; }

    @doc "Run a command whenever the text changes"
    fun TextField onChange(Chommand command) { command @=> changeCommand; return this; }

    @doc "Submit the field and run/broadcast any events"
    fun void submit() {
        blur();
        if (submitCommand != null) submitCommand.run();
        submitted.broadcast();
    }

    // ----------------------------------
    // Focus and Selection
    // ----------------------------------

    @doc "Take the keyboard away and collapse the selection"
    fun void blur() {
        if (isFocused()) editor.select(editor.cursor, editor.cursor);
        super.blur();
    }

    @doc "Return the position of the cursor"
    fun int cursor() { return editor.cursor; }

    @doc "Move the cursor (clearing the selection)"
    fun void cursor(int index) { select(index, index); }

    @doc "Select the text between two positions"
    fun void select(int from, int to) { editor.select(from, to); draw(); }

    @doc "Select all of the text"
    fun void selectAll() { select(0, editor.text.length()); }

    @doc "Return the selected text"
    fun string selection() { return editor.selection(); }

    // ----------------------------------
    // Editing
    // ----------------------------------

    // Draw the text and the box for the current state, fading while disabled
    @doc "(hidden)"
    fun void draw() {
        useBox(stateLook());
        (isDisabled ? DISABLED_ALPHA : 1.0) => view.fade;
        view.draw(isFocused());
    }

    // Swap the box in use (null for the built-in one)
    @doc "(hidden)"
    fun void useBox(GGen ggen) {
        if (ggen == null) view.defaultBox @=> ggen;
        if (view.box != ggen) view.setBox(ggen);
    }

    // Redraw and broadcast/run any events
    @doc "(hidden)"
    fun void edit(int hasChanged) {
        draw();
        if (!hasChanged) return;
        changed.broadcast();
        if (changeCommand != null) changeCommand.run();
    }

    @doc "Insert text at the cursor, replacing the selection"
    fun void insert(string value) { edit(editor.replace(editor.clean(value), false)); }

    @doc "Copy the selection to the clipboard"
    fun void copy() { if (!editor.isMasked && selection() != "") UI.clipboardText(selection()); }

    @doc "Cut the selection to the clipboard"
    fun void cut() {
        if (editor.isMasked || selection() == "") return;
        UI.clipboardText(selection());
        edit(editor.replace("", false));
    }

    @doc "Paste the clipboard"
    fun void paste() { insert(UI.clipboardText()); }

    @doc "Undo the last edit"
    fun void undo() { edit(editor.undo()); }

    @doc "Redo the last undone edit"
    fun void redo() { edit(editor.redo()); }

    // ----------------------------------
    // Keys (called by Text) and Mouse (called by Button)
    // ----------------------------------

    // Type at the cursor (a run of typing is one undo step)
    @doc "(hidden)"
    fun void type(string value) { edit(editor.replace(editor.clean(value), true)); }

    // Erase the selection, or a character or word before (-1) or after (1) the cursor
    @doc "(hidden)"
    fun void erase(int direction, int byWord) { edit(editor.erase(direction, byWord)); }

    // Move the cursor left (-1) or right (1) by a character or word, selecting with Shift
    @doc "(hidden)"
    fun void move(int direction, int shift, int byWord) { editor.move(direction, shift, byWord); draw(); }

    // Move the cursor to the start (-1) or end (1), selecting with Shift
    @doc "(hidden)"
    fun void moveToEnd(int direction, int shift) { editor.moveToEnd(direction, shift); draw(); }

    // Return true if a screen point is on the field
    @doc "(hidden)"
    fun int contains(vec2 screen) { return view.contains(localPoint(screen)); }

    // Place the cursor on a press (two clicks select a word, three select all), selecting with Shift
    @doc "(hidden)"
    fun void press(vec2 screen, int clicks, int shift) {
        true => isPressed;
        clicks => pressClicks;
        focus();
        view.indexAt(localPoint(screen).x) => int index;
        if (clicks == 2) editor.selectWord(index);
        else if (clicks >= 3) editor.select(0, editor.text.length());
        else editor.moveTo(index, shift);
        draw();
    }

    // Extend the selection while dragging (after a single click, so a double click keeps its word)
    @doc "(hidden)"
    fun void drag(vec2 screen) {
        if (pressClicks != 1 || !isFocused()) return;
        editor.moveTo(view.indexAt(localPoint(screen).x), true);
        draw();
    }

    // Return true if the field takes typing (buttons don't)
    @doc "(hidden)"
    fun int takesTyping() { return !isDisplayOnly; }

    @doc "(hidden)"
    fun int isInteractive() { return !isDisabled && !isDisplayOnly; }

    // Select the text when the keyboard arrives by Tab
    @doc "(hidden)"
    fun void tabIn() { selectAll(); }

    @doc "(hidden)"
    fun void blink(dur elapsed, dur rate) { view.blink(elapsed, rate, isFocused()); }

    // Return a screen point in the field's own space
    @doc "(hidden)"
    fun vec3 localPoint(vec2 screen) {
        ChodashUtils.toWorld(screen, posWorld()) - posWorld() => vec3 offset;
        scaWorld() => vec3 scale;
        return @(offset.x / scale.x, offset.y / scale.y, 0);
    }
}
