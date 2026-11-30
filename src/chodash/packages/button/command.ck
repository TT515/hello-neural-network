@import "button.ck"

@doc "A ButtonFocusCommand moves the keyboard to the next (1) or previous (-1) button (e.g. bind it to arrow keys for a menu)"
public class ButtonFocusCommand extends Chommand {

    @doc "The direction to move (1 for next, -1 for previous)"
    int direction;

    @doc "Construct a command that moves focus by a direction"
    fun @construct(int direction) { direction => this.direction; }

    @doc "Move the keyboard to the next or previous button"
    fun void run() {
        if (direction < 0) Button.focusPrevious();
        else Button.focusNext();
    }
}
