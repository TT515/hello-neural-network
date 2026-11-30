@import "../../core/command.ck"

@doc "A KeyboardCommand is a Chommand for keyboard bindings"
public class KeyboardCommand extends Chommand {

    // ---------------------------------------------
    // Reprinted for documentation clarity
    // ---------------------------------------------

    @doc "(OVERRIDE) The function called when the command is run"
    fun void run() {}

    @doc "(OVERRIDE) The function called when the command is held"
    fun void hold(dur elapsed) {}

    @doc "(OVERRIDE) The function called when the command is released"
    fun void release(dur elapsed) {}

    @doc "(OVERRIDE) The function called when a direction is intended"
    fun void move(vec2 direction) {}

}
