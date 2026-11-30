@import "command.ck"
@import "../../core/utils.ck"

@doc "A KeyboardHotkey manages the lifetime of a Chommand (with a possible scope)"
public class KeyboardHotkey {

    // ------------------------------------------
    // ChucK event to trigger the custom command
    // ------------------------------------------

    @doc "A pointer to the underlying Chommand."
    Chommand @ command;

    @doc "An (optional) pointer to an event that triggers the command."
    Event @ event;

    @doc "Construct a KeyboardHotkey that runs a Chommand whenever an event is signaled."
    fun @construct(Chommand c, Event e) { e @=> event; c @=> command; }

    // ------------------------------------------
    // Keys that the command is bound to (press and hold)
    // ------------------------------------------

    @doc "The key code that activates the hotkey when pressed."
    int key;

    @doc "The key codes that must already be held when the key is pressed (e.g. Left Shift)."
    int held[0];

    @doc "True while the hotkey is held down (from its press until its release)."
    int isHeld;

    @doc "Construct a KeyboardHotkey that runs a Chommand when a key is pressed (along with other held keys)."
    fun @construct(Chommand c, int key, int held[]) { c @=> command; key => this.key; held @=> this.held; }

    // ------------------------------------------
    // Hotkey scope to gate certain events
    // ------------------------------------------

    @doc "The (optional) scope of the hotkey (empty means always active)."
    "" => string scope;

    @doc "Construct a KeyboardHotkey that runs a Chommand whenever an event is signaled within a given scope."
    fun @construct(Chommand c, Event e, string scope) { this(c, e); scope => this.scope; }

    @doc "Construct a KeyboardHotkey that runs a Chommand when a key is pressed (along with other held keys) within a given scope."
    fun @construct(Chommand c, int key, int held[], string scope){ this(c, key, held); scope => this.scope; }

    // ------------------------------------------
    // Times and events to keep track of the hotkey state
    // ------------------------------------------

    @doc "An event broadcast whenever the hotkey is pressed (e.g. hotkey.pressed => now)."
    Event pressed;

    @doc "An event broadcast whenever the hotkey is released (e.g. hotkey.released => now)."
    Event released;

    // Time of the last press (read it through elapsed)
    @doc "(hidden)"
    time pressTime;

    @doc "Return how long the hotkey has been held (since its last press)."
    fun dur elapsed() { return now - pressTime; }

    // ------------------------------------------
    // Shred to keep track of the hotkey listener
    // ------------------------------------------

    @doc "(hidden)"
    Shred @ shred;

    // Stop the event listener (called by Keyboard.unbind)
    @doc "(hidden)"
    fun void stop() { if (shred != null) { shred.exit(); } }

    // ----------------------------------------
    // Keystroke Functions 
    // ----------------------------------------

    // Press down the key and broadcast the event
    @doc "(hidden)"
    fun void press() {
        true => isHeld;
        now => pressTime;

        // Execute the command if this is the first press
        command.holds++;
        if (command.holds == 1) {
            now => command.pressTime;
            command.run();
        }

        pressed.broadcast();
    }

    // Hold down the key and record the time
    @doc "(hidden)"
    fun void hold() {
        if (command.holdTime == now) return;
        now => command.holdTime;
        command.hold(command.elapsed());
    }

    // Release the key and broadcast the event
    @doc "(hidden)"
    fun void release() {
        false => isHeld;
        command.holds--;

        // Release the key if no other keys are held down
        if (command.holds == 0) command.release(command.elapsed());

        // Broadcast the event
        released.broadcast();
    }

    @doc "Return the name of a hotkey and the sequence of keys"
    fun string toString() {
        if (event != null) return "Event";
        "" => string name;
        for (0 => int i; i < held.size(); i++) ChodashUtils.keyName(held[i]) + "+" +=> name;
        return name + ChodashUtils.keyName(key);
    }
}