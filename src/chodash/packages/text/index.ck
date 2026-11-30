@import "../../core/index.ck"
@import "../button/index.ck"
@import "core/keys.ck"
@import "components/field.ck"
@import "components/button.ck"
@import "components/dropdown.ck"
@import "components/collapsible.ck"

@doc "Main Text class for typing settings. Call Text.update() every frame (it updates Button too)."
public class Text {

    // ----------------------------------
    // Settings
    // ----------------------------------

    @doc "The time a key is held before it repeats (default = 0.4 seconds)."
    0.4::second => static dur repeatDelay;

    @doc "The time between repeats of a held key (default = 0.1 seconds)."
    0.1::second => static dur repeatRate;

    @doc "The time the cursor stays shown or hidden while blinking (default = 0.5 seconds)."
    0.5::second => static dur blinkRate;

    @doc "The mouse cursor to show when hovering over a field (default = TextInput)."
    UI_MouseCursor.TextInput => static int hoverCursor;

    // ----------------------------------
    // Keys
    // ----------------------------------

    // Edit the focused field with the keys pressed or repeated this frame
    @doc "(hidden)"
    fun static void keys(TextField field) {
        TextKeys.holdingShift() => int shift;
        TextKeys.holdingAlt() => int byWord;

        // Shortcuts with Cmd or Ctrl
        if (TextKeys.holdingCommand() || TextKeys.holdingControl()) {
            if (TextKeys.fired(GWindow.KEY_A)) field.selectAll();
            if (TextKeys.fired(GWindow.KEY_C)) field.copy();
            if (TextKeys.fired(GWindow.KEY_X)) field.cut();
            if (TextKeys.fired(GWindow.KEY_V)) field.paste();
            if (TextKeys.fired(GWindow.KEY_Z) && shift) field.redo();
            else if (TextKeys.fired(GWindow.KEY_Z)) field.undo();
            if (TextKeys.fired(GWindow.KEY_Y)) field.redo();
        }

        // Typing and erasing
        TextKeys.typed() => string typed;
        if (typed != "") field.type(typed);
        if (TextKeys.fired(GWindow.KEY_BACKSPACE)) field.erase(-1, byWord);
        if (TextKeys.fired(GWindow.KEY_DELETE)) field.erase(1, byWord);

        // Moving
        if (TextKeys.fired(GWindow.KEY_LEFT)) arrow(field, -1);
        if (TextKeys.fired(GWindow.KEY_RIGHT)) arrow(field, 1);
        if (TextKeys.fired(GWindow.KEY_HOME)) field.moveToEnd(-1, shift);
        if (TextKeys.fired(GWindow.KEY_END)) field.moveToEnd(1, shift);

        // Submitting (Button handles Tab and Escape)
        if (TextKeys.fired(GWindow.KEY_ENTER)) field.submit();
    }

    // Move in the text (default = character, alt = word, cmd = line)
    @doc "(hidden)"
    fun static void arrow(TextField field, int direction) {
        if (TextKeys.holdingCommand()) field.moveToEnd(direction, TextKeys.holdingShift());
        else field.move(direction, TextKeys.holdingShift(), TextKeys.holdingAlt());
    }

    // ----------------------------------
    // Dropdowns
    // ----------------------------------

    // Escape, or a press away from an open dropdown, closes it
    @doc "(hidden)"
    fun static void closeDropdown() {
        TextDropdown.opened @=> TextDropdown @ dropdown;
        if (dropdown == null) return;
        if (TextKeys.fired(GWindow.KEY_ESCAPE)) dropdown.close();
        else if (GWindow.mouseLeftDown() && (Button.pressed == null || !dropdown.owns(Button.pressed))) dropdown.close();
    }

    // ----------------------------------
    // Updates
    // ----------------------------------

    @doc "(hidden)"
    static time lastUpdate;

    @doc "Update function to call every frame"
    fun static void update() {
        if (now == lastUpdate) return;
        now => lastUpdate;
        Button.update();
        GG.dt()::second => dur elapsed;
        TextKeys.update(elapsed, repeatDelay, repeatRate);
        closeDropdown();

        // Show the text cursor over a field (or while selecting in one)
        Button.hovered @=> Button @ hovered;
        Button.pressed @=> Button @ pressed;
        if ((hovered != null && hovered.takesTyping()) || (pressed != null && pressed.takesTyping())) UI.setMouseCursor(hoverCursor);

        // Type into the focused field
        if (!Button.isTyping()) return;
        Button.active $ TextField @=> TextField @ field;
        keys(field);
        field.blink(elapsed, blinkRate);
    }
}
