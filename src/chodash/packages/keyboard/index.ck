@import "../../core/index.ck"
@import "command.ck"
@import "hotkey.ck"
@import "axis.ck"

@doc "Keyboard class to easily configure shortcuts"
public class Keyboard {

    // ----------------------------------
    // Window Bookkeeping (Remove Escape Key)
    // ----------------------------------

    @doc "(hidden)"
    static Shred @ closeShred;

    @doc "(hidden)"
    fun static void handleClose() {
        while (true) {
            GWindow.closeEvent() => now;
            if (!GWindow.key(GWindow.KEY_ESCAPE)) GWindow.close();
        }
    }

    @doc "Prevent Escape from closing the ChugL window (default behavior)"
    fun static void reserveEscape() {
        GWindow.closeable(false);
        if (closeShred != null) closeShred.exit();
        spork ~ handleClose() @=> closeShred;
    }

    // ----------------------------------
    // Hotkey Execution
    // ----------------------------------

    // Run a hotkey every time the event is signaled
    @doc "(hidden)"
    fun static void dispatch(KeyboardHotkey hotkey) {
        while (true) {
            hotkey.event => now;
            if (Chodash.isScopeActive(hotkey.scope)) hotkey.command.run();
        }
    }

    // ----------------------------------
    // Hotkey Bindings
    // ----------------------------------

    // List of bound hotkeys
    @doc "The list of currently bound hotkeys"
    static KeyboardHotkey hotkeys[0];

    @doc "The list of currently bound axes"
    static KeyboardAxis axes[0];

    @doc "(hidden)"
    fun static KeyboardHotkey addHotkey(KeyboardHotkey hotkey){ hotkeys << hotkey; return hotkey; }

    @doc "(hidden)"
    fun static KeyboardAxis addAxis(KeyboardAxis binding){ axes << binding; return binding; }

    @doc "Bind a Chommand to run whenever an event is signaled within a given scope"
    fun static KeyboardHotkey @ bind(Chommand command, Event event, string scope) {
        KeyboardHotkey hotkey(command, event, scope);
        spork ~ dispatch(hotkey) @=> hotkey.shred;
        me.yield();
        return addHotkey(hotkey);
    }

    @doc "Bind a Chommand to run whenever an event is signaled"
    fun static KeyboardHotkey @ bind(Chommand command, Event event) { return bind(command, event, ""); }

    @doc "Bind a Chommand to run whenever a key is pressed (along with other held keys)."
    fun static KeyboardHotkey @ bind(Chommand command, int key, int held[]) { return addHotkey(new KeyboardHotkey(command, key, held)); }
    
    @doc "Bind a Chommand to run whenever a key is pressed (along with other held keys) within a given scope."
    fun static KeyboardHotkey @ bind(Chommand command, int key, int held[], string scope) { return addHotkey(new KeyboardHotkey(command, key, held, scope)); }
    
    @doc "Bind a Chommand to run whenever a key is pressed within a given scope."
    fun static KeyboardHotkey @ bind(Chommand command, int key, string scope) { return bind(command, key, (int held[0]), scope);}
    
    @doc "Bind a Chommand to run whenever a key is pressed."
    fun static KeyboardHotkey @ bind(Chommand command, int key) { return bind(command, key, (int held[0]));}
    
    @doc "Bind a Chommand to run whenever an axis of keys is navigated (e.g. WASD or Arrow Keys)."
    fun static KeyboardAxis @ bindAxis(Chommand command, int up, int down, int left, int right) { return addAxis(new KeyboardAxis(command, up, down, left, right)); }
    
    @doc "Bind a Chommand to run whenever an axis of keys is navigated within a given scope."
    fun static KeyboardAxis @ bindAxis(Chommand command, int up, int down, int left, int right, string scope) { return addAxis(new KeyboardAxis(command, up, down, left, right, scope)); }

    // ----------------------------------
    // Hotkey Rebindings
    // ----------------------------------

    @doc "Rebind a hotkey to a new configuration of pressed and held keys"
    fun static void rebind(KeyboardHotkey hotkey, int key, int held[]) {
        if (hotkey.isHeld) hotkey.release();
        key => hotkey.key; held @=> hotkey.held;
    }

    @doc "Rebind a hotkey to a new pressed key"
    fun static void rebind(KeyboardHotkey hotkey, int key) { rebind(hotkey, key, (int held[0])); }

    // ----------------------------------
    // Hotkey Unbindings
    // ----------------------------------

    @doc "Unbind a key-based binding"
    fun static void unbind(KeyboardHotkey hotkey) {
        hotkey.stop();
        if (hotkey.isHeld) hotkey.release();
        for (0 => int i; i < hotkeys.size(); i++) {
            if (hotkeys[i] == hotkey) { hotkeys.erase(i); break; }
        }
    }


    @doc "Unbind an axis-based binding"
    fun static void unbindAxis(KeyboardAxis binding) {
        if (binding.direction.magnitude() > 0) binding.command.move(@(0, 0));
        for (0 => int i; i < axes.size(); i++) {
            if (axes[i] == binding) { axes.erase(i); break; }
        }
    }

    @doc "Unbind all hotkeys and axes"
    fun static void clear() {
        while (hotkeys.size() > 0) unbind(hotkeys[0]);
        while (axes.size() > 0) unbindAxis(axes[0]);
    }

    // ----------------------------------
    // Hotkey Holdings
    // ----------------------------------

    @doc "Return true if a key is held (by key code)"
    fun static int isKeyHeld(int key) { return (GWindow.key(key)); }

    @doc "Return true if a hotkey's key and all of its held keys are down"
    fun static int isHotkeyHeld(KeyboardHotkey hotkey) {
        if (!GWindow.key(hotkey.key)) return false;
        for (0 => int i; i < hotkey.held.size(); i++) {
            if (!isKeyHeld(hotkey.held[i])) return false;
        }
        return true;
    }

    @doc "Return true if a command is held through any of its bindings (e.g. is Jump held?)"
    fun static int isHeld(Chommand command) {
        return command.holds > 0;
    }

    // ----------------------------------
    // Hotkey Utils
    // ----------------------------------

    @doc "Return every hotkey bound to a command (e.g. to show or rebind its keys)"
    fun static KeyboardHotkey[] find(Chommand command) {
        KeyboardHotkey found[0];
        for (0 => int i; i < hotkeys.size(); i++) {
            if (hotkeys[i].command == command) found << hotkeys[i];
        }
        return found;
    }

    @doc "Return a float corresponding to an axis of motion (e.g. 1 if only the positive key is pressed, -1 if only negative, 0 if both)"
    fun static float axis(int negative, int positive) {
        if (isCaptured) return 0;
        return isKeyHeld(positive) - isKeyHeld(negative);
    }

    @doc "Return a 2D vector representing two axes of motion (e.g. @(-1/0/1 for left/none/right, -1/0/1 for down/none/up))"
    fun static vec2 axis(int up, int down, int left, int right) {
        @(axis(left, right), axis(down, up)) => vec2 direction;
        if (direction.magnitude() > 1) direction.normalize();
        return direction;
    }

    // ----------------------------------
    // Hotkey Detection
    // ----------------------------------

    // Activate all hotkeys when a key is pressed
    @doc "(hidden)"
    fun static void press(int key) {
        KeyboardHotkey matches[0];

        // Find the best hotkey match (most keys pressed)
        0 => int most;

        // Iterate over all registered hotkeys
        for (0 => int i; i < hotkeys.size(); i++) {
            hotkeys[i] @=> KeyboardHotkey hotkey;
            if (hotkey.key != key || hotkey.isHeld) continue;
            if (!Chodash.isScopeActive(hotkey.scope) || !isHotkeyHeld(hotkey)) continue;
            if (hotkey.held.size() > most) hotkey.held.size() => most;
            matches << hotkey;
        }

        // Activate all hotkeys with the best match
        for (KeyboardHotkey match : matches) {
            if (match.held.size() == most) match.press();
        }
    }

    // Apply the direction to the command
    @doc "(hidden)"
    fun static void move(KeyboardAxis binding) {
        vec2 direction;
        if (Chodash.isScopeActive(binding.scope)) axis(binding.up, binding.down, binding.left, binding.right) => direction;
        if (direction.magnitude() > 0 || binding.direction.magnitude() > 0) binding.command.move(direction);
        direction => binding.direction;
    }

    // ----------------------------------
    // Hotkey Updates
    // ----------------------------------

    @doc "(hidden)"
    static time lastUpdate;

    @doc "(hidden)"
    static int isCaptured;

    @doc "Update function to call every frame"
    fun static void update() {
        if (now == lastUpdate) return;
        now => lastUpdate;
        UI.isAnyItemActive() || Chodash.isTyping => isCaptured;

        // Copy all hotkeys (so we can modify while iterating)
        KeyboardHotkey _hotkeys[0];
        KeyboardAxis _axes[0];
        for (0 => int i; i < hotkeys.size(); i++) _hotkeys << hotkeys[i];
        for (0 => int i; i < axes.size(); i++) _axes << axes[i];

        // Iterate over keys/axes and apply the appropriate events
        for (KeyboardHotkey key : _hotkeys) {
            if (!key.isHeld) continue;
            if (isHotkeyHeld(key)) key.hold();
            else key.release();
        }
        for (KeyboardAxis axis : _axes) move(axis);

        // Press all keys unless a UI event is being captured
        if (isCaptured) return;
        GWindow.keysDown() @=> int keys[];
        for (0 => int i; i < keys.size(); i++) press(keys[i]);
    }
}
