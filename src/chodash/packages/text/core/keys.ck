@doc "TextKeys turns key codes into characters and repeats held keys"
public class TextKeys {

    // --------------------------------
    // Constants
    // --------------------------------

    // Shifted symbols of a US keyboard, in pairs
    @doc "(hidden)"
    "`~1!2@3#4$5%6^7&8*9(0)-_=+[{]}\\|;:'\",<.>/?" => static string SHIFTED;

    // Capital letters
    @doc "(hidden)"
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ" => static string CAPITALS;

    // Numbers
    @doc "(hidden)"
    "0123456789" => static string NUMBERS;

    // Special characters (!, etc.)
    @doc "(hidden)"
    "!@#$%^&*()_+{}[]|:\"<>?" => static string SPECIALS;

    // --------------------------------
    // Characters
    // --------------------------------

    @doc "Return the character of a key (or an empty string)"
    fun static string character(int key, int shift) {
        if (key < GWindow.KEY_SPACE || key > GWindow.KEY_GRAVEACCENT) return "";
        " " => string plain;
        plain.setCharAt(0, key);

        // Handle letters as upper/lower case
        if (key >= GWindow.KEY_A && key <= GWindow.KEY_Z) return shift ? plain : plain.lower();
        if (!shift) return plain;

        // Handle shifted symbols
        SHIFTED.find(plain) => int index;
        if (index < 0) return plain;
        return SHIFTED.substring(index + 1, 1);
    }

    @doc "Return the characters typed this frame"
    fun static string typed() {
        if (holdingCommand() || holdingControl()) return "";
        holdingShift() => int isShifted;
        "" => string text;
        for (int key : fires) character(key, isShifted) +=> text;
        return text;
    }

    // --------------------------------
    // Modifiers
    // --------------------------------

    @doc "Return true if Shift is held"
    fun static int holdingShift() { return GWindow.key(GWindow.KEY_LEFTSHIFT) || GWindow.key(GWindow.KEY_RIGHTSHIFT); }

    @doc "Return true if Cmd or Ctrl is held"
    fun static int holdingCommand() { return GWindow.key(GWindow.KEY_LEFTSUPER) || GWindow.key(GWindow.KEY_RIGHTSUPER); }

    @doc "Return true if Option, Alt, or Ctrl is held"
    fun static int holdingAlt() { return GWindow.key(GWindow.KEY_LEFTALT) || GWindow.key(GWindow.KEY_RIGHTALT) || holdingControl(); }

    @doc "(hidden)"
    fun static int holdingControl() { return GWindow.key(GWindow.KEY_LEFTCONTROL) || GWindow.key(GWindow.KEY_RIGHTCONTROL); }

    // --------------------------------
    // Repeats
    // --------------------------------

    // Held keys and the time until each repeats
    @doc "(hidden)"
    static int held[0];

    @doc "(hidden)"
    static dur timers[0];

    // Keys pressed or repeated this frame
    @doc "(hidden)"
    static int fires[0];

    @doc "Update the repeats of held keys"
    fun static void update(dur elapsed, dur delay, dur rate) {
        fires.clear();

        // Iterate over all currently held keys
        for (held.size() - 1 => int i; i >= 0; i--) {

            // Remove keys that are no longer held
            if (!GWindow.key(held[i])) { held.erase(i); timers.erase(i); continue; }

            // Update the timer and fire if the time is now
            elapsed -=> timers[i];
            if (timers[i] <= 0::second) { fires << held[i]; rate => timers[i]; }
        }

        // Fire key presses right away
        for (int key : GWindow.keysDown()) {
            fires << key;
            held << key;
            timers << delay;
        }
    }

    @doc "Return true if a key was pressed or repeated this frame"
    fun static int fired(int key) {
        for (int fire : fires) if (fire == key) return true;
        return false;
    }
}
