@doc "MouseUtils holds mouse button names"
public class MouseUtils {

    // --------------------------------
    // Mouse Buttons
    // --------------------------------

    @doc "(hidden)"
    0 => static int LEFT;

    @doc "(hidden)"
    1 => static int RIGHT;

    @doc "Return the name of a mouse button given its button code (e.g. 'Left Click')."
    fun static string buttonName(int button) {
        if (button == LEFT) return "Left Click";
        if (button == RIGHT) return "Right Click";
        return "Mouse";
    }
}
