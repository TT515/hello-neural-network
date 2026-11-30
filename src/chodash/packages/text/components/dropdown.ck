@import "button.ck"

@doc "A TextDropdown is a button that opens a list of options to choose from (onChange runs when one is chosen)"
public class TextDropdown extends TextButton {

    // ----------------------------------
    // Style Constants
    // ----------------------------------

    // Depth of the options in front of anything below the dropdown
    @doc "(hidden)"
    0.01 => static float MENU_DEPTH;

    // ----------------------------------
    // Dropdowns
    // ----------------------------------

    @doc "The dropdown that is open (or null)"
    static TextDropdown @ opened;

    // ----------------------------------
    // Dropdown State
    // ----------------------------------

    @doc "The index of the chosen option (-1 for none)"
    -1 => int chosen;

    @doc "Whether the options are showing"
    int isOpen;

    @doc "(hidden)"
    string choices[0];

    // A button for each option (kept and reused)
    @doc "(hidden)"
    TextButton @ optionButtons[0];

    // Holds the option buttons below the dropdown while open
    @doc "(hidden)"
    GGen menu;

    // ----------------------------------
    // Construction
    // ----------------------------------

    @doc "Construct a dropdown (default = 3 units wide)"
    fun @construct() { this(3.0, (string none[0])); }

    @doc "Construct a dropdown of a width with options (choosing the first)"
    fun @construct(float width, string names[]) {
        Color.linear(Color.hex(0x1e2227)) => idleColor;
        Color.linear(Color.hex(0x2b3138)) => hoveredColor;
        Color.linear(Color.hex(0x16191d)) => pressedColor;
        true => view.hasArrow;
        width => view.width;
        align(0);
        menu.posZ(MENU_DEPTH);
        options(names);
        if (names.size() > 0) choose(0);
    }

    // ----------------------------------
    // Options
    // ----------------------------------

    @doc "Set the options (keeping the chosen one if it still exists)"
    fun TextDropdown options(string names[]) {
        choices.clear();
        for (string name : names) choices << name;

        // Make a button for each new option
        while (optionButtons.size() < choices.size()) {
            new TextButton(view.width, "") @=> TextButton @ button;
            button.onClick(new TextChoiceCommand(this, optionButtons.size()));
            button.hoverColor(Color.linear(Color.hex(0x0967d2))).pressColor(Color.linear(Color.hex(0x0552b5)));
            button.boxColor(Color.linear(Color.hex(0x1e2227))).align(0);
            optionButtons << button;
        }
        for (0 => int i; i < choices.size(); i++) optionButtons[i].text(choices[i]);

        // Forget a choice that no longer exists
        if (chosen >= choices.size()) -1 => chosen;
        text(chosen < 0 ? "" : choices[chosen]);
        if (isOpen) open();
        return this;
    }

    @doc "Return the button of an option (e.g. to give it a custom box)"
    fun TextButton option(int index) { return optionButtons[index]; }

    @doc "Choose an option by index and close the dropdown"
    fun void choose(int index) {
        active @=> Button @ typing;
        close();

        // Hand the keyboard back to the dropdown if an option had it
        if (typing != null && typing != this && owns(typing)) focus();
        if (index < 0 || index >= choices.size() || index == chosen) return;
        index => chosen;
        editor.set(choices[index]);
        edit(true);
    }

    @doc "Return true if a button is the dropdown or one of its options"
    fun int owns(Button field) {
        if (field == this) return true;
        for (TextButton button : optionButtons) if (button == field) return true;
        return false;
    }

    // ----------------------------------
    // Opening and Closing
    // ----------------------------------

    @doc "Show the options below the dropdown (closing any other dropdown)"
    fun void open() {
        if (opened != null && opened != this) opened.close();
        this @=> opened;
        true => isOpen;
        true => view.isArrowUp;

        // Match the dropdown's style and stack the options below it, apart enough for focus rings
        2 * (view.boxHalfHeight() + TextView.BORDER_WIDTH * view.size) => float step;
        for (0 => int i; i < choices.size(); i++) {
            optionButtons[i] @=> TextButton @ button;
            button.font(view.metrics.path).size(view.size).lineHeight(view.lineHeight).padding(view.padding).round(view.radius).color(view.color);
            button.width(view.width + view.arrowSpace());
            button.pos(@(0, -(i + 1) * step, 0));
            button --> menu;
        }
        menu --> this;
        draw();
    }

    @doc "Hide the options"
    fun void close() {
        if (opened == this) null @=> opened;
        false => isOpen;
        false => view.isArrowUp;
        for (TextButton button : optionButtons) if (button.parent() == menu) button --< menu;
        if (menu.parent() == this) menu --< this;
        draw();
    }

    @doc "Open or close the dropdown and run/broadcast any events"
    fun void click() {
        if (isDisabled) return;
        if (isOpen) close();
        else open();
        super.click();
    }
}

// Choose an option when its button is clicked
class TextChoiceCommand extends Chommand {
    TextDropdown @ dropdown;
    int index;
    fun @construct(TextDropdown dropdown, int index) { dropdown @=> this.dropdown; index => this.index; }
    fun void run() { dropdown.choose(index); }
}
