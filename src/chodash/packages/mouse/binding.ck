@import "../../core/utils.ck"
@import "utils.ck"
@import "command.ck"
@import "target.ck"

@doc "A MouseBinding manages a MouseCommand (with a possible target and scope)"
public class MouseBinding {

    // ------------------------------------------
    // Mouse button that the command is bound to (with held keys)
    // ------------------------------------------

    @doc "A pointer to the underlying MouseCommand."
    MouseCommand @ command;

    @doc "The mouse button of the binding (Mouse.LEFT or Mouse.RIGHT, or -1 for hovers, drops, and scrolls)."
    int button;

    @doc "The key codes that must be held when the button is pressed (e.g. Left Shift)."
    int held[0];

    @doc "True while the button is held down (from its press until its release)."
    int isHeld;

    @doc "Construct a MouseBinding that runs a MouseCommand when a button is pressed (along with other held keys)."
    fun @construct(MouseCommand c, int button, int held[]) { c @=> command; button => this.button; held @=> this.held; }

    // ------------------------------------------
    // Optional target to gate the cursor position
    // ------------------------------------------

    @doc "The (optional) target the cursor must be inside (null for anywhere)."
    MouseTarget @ target;

    @doc "Construct a MouseBinding that runs a MouseCommand when a button is pressed over a target."
    fun @construct(MouseCommand c, int button, int held[], MouseTarget target) { this(c, button, held); target @=> this.target; }

    // ------------------------------------------
    // Binding scope to gate certain events
    // ------------------------------------------

    @doc "The (optional) scope of the binding (empty means always active)."
    "" => string scope;

    @doc "Construct a MouseBinding that runs a MouseCommand when a button is pressed over a target within a given scope."
    fun @construct(MouseCommand c, int button, int held[], MouseTarget target, string scope) { this(c, button, held, target); scope => this.scope; }

    @doc "Construct a target-only MouseBinding (for hovers, drops, and scrolls) within a given scope."
    fun @construct(MouseCommand c, MouseTarget target, string scope) { c @=> command; -1 => button; target @=> this.target; scope => this.scope; }

    // ------------------------------------------
    // Drag payload and state (only used by draggable bindings)
    // ------------------------------------------

    @doc "True if pressing the binding can start a drag."
    int isDraggable;

    // True once the current press has become a drag (so it doesn't also click)
    @doc "(hidden)"
    int isDragged;

    @doc "The (optional) type of the drag payload (e.g. 'item')."
    string type;

    @doc "The (optional) payload object carried by drags from this binding."
    Object @ data;

    // ------------------------------------------
    // Times and positions to keep track of the binding state
    // ------------------------------------------

    @doc "True while the cursor is hovering over the target (for hover bindings)."
    int isHovered;

    // Time of the last press (read it through elapsed)
    @doc "(hidden)"
    time pressTime;

    // Screen position of the last press (used to detect the start of a drag)
    @doc "(hidden)"
    vec2 pressPos;

    @doc "Return how long the button has been held (since its last press)."
    fun dur elapsed() { return now - pressTime; }

    @doc "Return true if the cursor is inside the target (or there is no target)."
    fun int isInside() { return target == null || target.contains(); }

    // ----------------------------------------
    // Button Functions
    // ----------------------------------------

    // Press down the button and record the position
    @doc "(hidden)"
    fun void press() {
        true => isHeld;
        false => isDragged;
        now => pressTime;
        GWindow.mousePos() => pressPos;

        // Execute the command if this is the first press
        command.holds++;
        if (command.holds == 1) {
            now => command.pressTime;
            command.run();
        }
    }

    // Hold down the button and record the time
    @doc "(hidden)"
    fun void hold() {
        if (command.holdTime == now) return;
        now => command.holdTime;
        command.hold(command.elapsed());
    }

    // Release the button
    @doc "(hidden)"
    fun void release() {
        false => isHeld;
        command.holds--;

        // Release the command if no other bindings are held down
        if (command.holds == 0) command.release(command.elapsed());
    }

    @doc "Return the name of the binding and its sequence of keys and buttons (e.g. 'Left Shift + Left Click')."
    fun string toString() {
        "" => string name;
        for (0 => int i; i < held.size(); i++) ChodashUtils.keyName(held[i]) + "+" +=> name;
        return name + MouseUtils.buttonName(button);
    }
}
