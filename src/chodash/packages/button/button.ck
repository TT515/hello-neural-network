@import "../../core/index.ck"
@import "../mouse/target.ck"

@doc "A Button is any GGen that can be hovered, pressed, clicked, and focused (call Button.update() every frame)"
public class Button extends GGen {

    // ----------------------------------
    // Settings
    // ----------------------------------

    @doc "The threshold for a double click (default = 0.3 seconds)."
    0.3::second => static dur doubleClickTime;

    @doc "The mouse cursor to show when hovering over a button (default = Hand)."
    UI_MouseCursor.Hand => static int hoverCursor;

    // ----------------------------------
    // Buttons
    // ----------------------------------

    @doc "Every button, in creation/Tab order"
    static Button @ buttons[0];

    @doc "The button that has the keyboard (or null)"
    static Button @ active;

    @doc "The button under the mouse (or null)"
    static Button @ hovered;

    @doc "(hidden)"
    static Button @ pressed;

    // The last button pressed, when, and how many times in a row
    @doc "(hidden)"
    static Button @ lastPressed;

    @doc "(hidden)"
    static time pressTime;

    @doc "(hidden)"
    static int clicks;

    // ----------------------------------
    // Button State
    // ----------------------------------

    @doc "The scope of the button (it only works while the scope is active)"
    string scope;

    @doc "Whether the button is turned off"
    int isDisabled;

    @doc "Whether the mouse is over the button"
    int isHovered;

    @doc "Whether the button is held down"
    int isPressed;

    // The hit region around the button
    @doc "(hidden)"
    MouseTarget @ target;

    // ----------------------------------
    // (Optional) Looks
    // ----------------------------------

    // The GGens shown while idle, hovered or focused, pressed, and disabled (null for none)
    @doc "(hidden)"
    GGen @ idleLook;

    @doc "(hidden)"
    GGen @ hoverLook;

    @doc "(hidden)"
    GGen @ pressLook;

    @doc "(hidden)"
    GGen @ disabledLook;

    // The GGen showing now
    @doc "(hidden)"
    GGen @ shownLook;

    // The image file and size of a button made from an image
    @doc "(hidden)"
    string imagePath;

    @doc "(hidden)"
    vec2 imageSize;

    // ----------------------------------
    // Commands and Events
    // ----------------------------------

    @doc "(hidden)"
    Chommand @ clickCommand;

    @doc "(hidden)"
    Chommand @ hoverCommand;

    @doc "(hidden)"
    Chommand @ leaveCommand;

    @doc "The event broadcast when the button is clicked"
    Event clicked;

    @doc "The event broadcast when the button gets the keyboard"
    Event focused;

    @doc "The event broadcast when the button lets the keyboard go"
    Event blurred;

    // ----------------------------------
    // Construction
    // ----------------------------------

    @doc "Construct an invisible button 1 unit wide and tall"
    fun @construct() { this(@(1, 1)); }

    @doc "Construct an invisible button of a size (e.g. over part of an image)"
    fun @construct(vec2 size) {
        new MouseTarget(this, size) @=> target;
        buttons << this;
    }

    @doc "Construct a button that shows a GGen, with a size"
    fun @construct(GGen ggen, vec2 size) {
        this(size);
        box(ggen);
    }

    @doc "Construct a button that shows an image file fit to a size"
    fun @construct(string path, vec2 size) {
        this(size);
        path => imagePath;
        size => imageSize;
        box(image(path, size));
    }

    @doc "Set the size of the button's hit region (scaled with the button)"
    fun Button resize(vec2 size) { size => target.size; return this; }

    // ----------------------------------
    // Looks
    // ----------------------------------

    @doc "Show a GGen while idle"
    fun Button box(GGen ggen) { ggen @=> idleLook; draw(); return this; }

    @doc "Show a GGen while hovered or focused (null to keep the box)"
    fun Button hoverBox(GGen ggen) { ggen @=> hoverLook; draw(); return this; }

    @doc "Show a GGen while held down (null to keep the box)"
    fun Button pressBox(GGen ggen) { ggen @=> pressLook; draw(); return this; }

    @doc "Show a GGen while disabled (null to keep the box)"
    fun Button disabledBox(GGen ggen) { ggen @=> disabledLook; draw(); return this; }

    @doc "Brighten (above 1) or darken (below 1) the image while hovered or focused (default = 1, for buttons made from an image file)"
    fun Button hoverBrightness(float brightness) {
        if (imagePath != "") hoverBox(image(imagePath, imageSize, brightness));
        return this;
    }

    @doc "Brighten (above 1) or darken (below 1) the image while held down (default = 1, for buttons made from an image file)"
    fun Button pressBrightness(float brightness) {
        if (imagePath != "") pressBox(image(imagePath, imageSize, brightness));
        return this;
    }

    @doc "Return a flat image from a file fit to a size (e.g. for hoverBox or pressBox)"
    fun static GMesh image(string path, vec2 size) { return image(path, size, 1.0); }

    // Return an image with its colors scaled by a brightness (magenta if the file is missing)
    @doc "(hidden)"
    fun static GMesh image(string path, vec2 size, float brightness) {
        FlatMaterial material;
        material.transparent(true);
        ChodashUtils.texture(path) @=> Texture @ texture;
        if (texture == null) {
            <<< "Button: could not load", path >>>;
            material.color(@(1, 0, 1));
        } else {
            material.colorMap(texture);
            material.color(@(brightness, brightness, brightness));
        }

        // Sample smoothly without wrapping at the edges
        TextureSampler sampler;
        TextureSampler.Filter_Linear => sampler.filterMin => sampler.filterMag;
        TextureSampler.Wrap_Clamp => sampler.wrapU => sampler.wrapV;
        material.sampler(sampler);

        GMesh mesh(new PlaneGeometry, material);
        mesh.sca(@(size.x, size.y, 1));
        return mesh;
    }

    // ----------------------------------
    // Behavior
    // ----------------------------------

    @doc "Run a command when the button is clicked"
    fun Button onClick(Chommand command) { command @=> clickCommand; return this; }

    @doc "Run a command when the mouse moves onto the button"
    fun Button onHover(Chommand command) { command @=> hoverCommand; return this; }

    @doc "Run a command when the mouse leaves the button"
    fun Button onLeave(Chommand command) { command @=> leaveCommand; return this; }

    @doc "Set the scope of the button (it only works while the scope is active)"
    fun Button inScope(string name) { name => scope; return this; }

    @doc "Turn the button off (or back on)"
    fun Button disabled(int on) {
        on => isDisabled;
        if (on) blur();
        draw();
        return this;
    }

    @doc "Click the button and run/broadcast any events (unless it is disabled)"
    fun void click() {
        if (isDisabled) return;
        if (clickCommand != null) clickCommand.run();
        clicked.broadcast();
    }

    // ----------------------------------
    // Focus
    // ----------------------------------

    @doc "Give the button the keyboard (Enter or Space clicks it, Tab moves on, Escape lets go)"
    fun void focus() {
        if (active == this || !isInteractive() || !Chodash.isScopeActive(scope)) return;
        if (active != null) active.blur();
        this @=> active;
        if (takesTyping()) true => Chodash.isTyping;
        draw();
        focused.broadcast();
    }

    @doc "Take the keyboard away from the button"
    fun void blur() {
        if (active != this) return;
        null @=> active;
        false => Chodash.isTyping;
        draw();
        blurred.broadcast();
    }

    @doc "Return true if the button has the keyboard"
    fun int isFocused() { return active == this; }

    @doc "Focus the next button that can be focused (e.g. bind it to Down for a menu)"
    fun static void focusNext() { cycle(1); }

    @doc "Focus the previous button that can be focused (e.g. bind it to Up for a menu)"
    fun static void focusPrevious() { cycle(-1); }

    // Move the keyboard through the buttons by a direction, wrapping around
    @doc "(hidden)"
    fun static void cycle(int direction) {
        buttons.size() => int count;
        if (count == 0) return;
        -1 => int start;
        for (0 => int i; i < count; i++) if (buttons[i] == active) i => start;
        if (start < 0 && direction < 0) count => start;
        for (1 => int step; step <= count; step++) {
            buttons[((start + direction * step) % count + count) % count] @=> Button @ next;
            if (!canFocus(next)) continue;
            next.focus();
            next.tabIn();
            return;
        }
    }

    // ----------------------------------
    // Forgetting
    // ----------------------------------

    @doc "Forget a button (unfocusing it first)"
    fun static void remove(Button button) {
        button.blur();
        if (hovered == button) null @=> hovered;
        if (pressed == button) null @=> pressed;
        if (lastPressed == button) null @=> lastPressed;
        for (0 => int i; i < buttons.size(); i++) if (buttons[i] == button) { buttons.erase(i); break; }
    }

    @doc "Forget every button (e.g. when leaving a screen)"
    fun static void clear() {
        if (active != null) active.blur();
        null @=> hovered;
        null @=> pressed;
        null @=> lastPressed;
        buttons.clear();
    }

    // ----------------------------------
    // Looks and Input (overridden by text fields)
    // ----------------------------------

    // Show the GGen for the current state
    @doc "(hidden)"
    fun void draw() {
        stateLook() @=> GGen @ look;
        if (look == shownLook) return;
        if (shownLook != null && shownLook.parent() == this) shownLook --< this;
        look @=> shownLook;
        if (look != null) look --> this;
    }

    // Return the GGen for the current state (falling back to the idle box)
    @doc "(hidden)"
    fun GGen @ stateLook() {
        if (isDisabled && disabledLook != null) return disabledLook;
        if (isPressed && pressLook != null) return pressLook;
        if ((isHovered || isFocused()) && hoverLook != null) return hoverLook;
        return idleLook;
    }

    // Return true if a screen point is on the button (the target reads the cursor)
    @doc "(hidden)"
    fun int contains(vec2 screen) { return target.contains(); }

    @doc "(hidden)"
    fun void press(vec2 screen, int clicks, int shift) { true => isPressed; draw(); }

    @doc "(hidden)"
    fun void drag(vec2 screen) {}

    // Click if the press ends on the button
    @doc "(hidden)"
    fun void release(vec2 screen) {
        if (!isPressed) return;
        false => isPressed;
        draw();
        if (contains(screen)) click();
    }

    // Show the mouse over the button and run any hover command
    @doc "(hidden)"
    fun void hover(int on) {
        if (on == isHovered) return;
        on => isHovered;
        draw();
        if (on && hoverCommand != null) hoverCommand.run();
        if (!on && leaveCommand != null) leaveCommand.run();
    }

    // Return true if the button takes typing (text fields do)
    @doc "(hidden)"
    fun int takesTyping() { return false; }

    // Return true if the button can be hovered, pressed, and focused
    @doc "(hidden)"
    fun int isInteractive() { return !isDisabled; }

    // Called when the keyboard arrives by key (text fields select their text)
    @doc "(hidden)"
    fun void tabIn() {}

    // ----------------------------------
    // Finding Buttons
    // ----------------------------------

    // Return true if a button is interactive, in the scene, and its scope is active
    @doc "(hidden)"
    fun static int canFocus(Button button) {
        if (!button.isInteractive() || !Chodash.isScopeActive(button.scope)) return false;
        button @=> GGen @ node;
        while (node != null && node != GG.scene()) node.parent() @=> node;
        return node != null;
    }

    // Return the frontmost button under a screen point (or null)
    @doc "(hidden)"
    fun static Button @ buttonAt(vec2 screen) {
        Button @ front;
        for (Button button : buttons) {
            if (!canFocus(button) || !button.contains(screen)) continue;
            if (front == null || button.posWorld().z > front.posWorld().z) button @=> front;
        }
        return front;
    }

    // Return true if a text field has the keyboard
    @doc "(hidden)"
    fun static int isTyping() { return active != null && active.takesTyping(); }

    // ----------------------------------
    // Mouse
    // ----------------------------------

    // Hover, press, drag, and release the button under the mouse
    @doc "(hidden)"
    fun static void pointer() {
        GWindow.mousePos() => vec2 screen;
        buttonAt(screen) @=> Button @ button;
        moveHover(button);
        if (button != null && !button.takesTyping()) UI.setMouseCursor(hoverCursor);
        if (GWindow.mouseLeftDown()) startPress(screen, button);
        else if (!GWindow.mouseLeft()) endPress(screen);
        else if (pressed != null) pressed.drag(screen);
    }

    // Move the hover to a button (or none)
    @doc "(hidden)"
    fun static void moveHover(Button button) {
        if (button == hovered) return;
        if (hovered != null) hovered.hover(false);
        button @=> hovered;
        if (button != null) button.hover(true);
    }

    // Press a button, counting clicks in a row (the mouse only focuses text fields)
    @doc "(hidden)"
    fun static void startPress(vec2 screen, Button button) {
        if ((button == null || !button.takesTyping()) && active != null) active.blur();
        button @=> pressed;
        if (button == null) return;
        ((button == lastPressed && now - pressTime < doubleClickTime) ? clicks + 1 : 1) => clicks;
        button @=> lastPressed;
        now => pressTime;
        button.press(screen, clicks, GWindow.key(GWindow.KEY_LEFTSHIFT) || GWindow.key(GWindow.KEY_RIGHTSHIFT));
    }

    // Let go of the pressed button
    @doc "(hidden)"
    fun static void endPress(vec2 screen) {
        if (pressed != null) pressed.release(screen);
        null @=> pressed;
    }

    // ----------------------------------
    // Keys
    // ----------------------------------

    // Tab moves the keyboard on, Escape lets it go, and Enter or Space clicks a focused button
    @doc "(hidden)"
    fun static void keys() {
        if (active == null) return;
        if (GWindow.keyDown(GWindow.KEY_TAB)) {
            if (GWindow.key(GWindow.KEY_LEFTSHIFT) || GWindow.key(GWindow.KEY_RIGHTSHIFT)) focusPrevious();
            else focusNext();
        }
        else if (GWindow.keyDown(GWindow.KEY_ESCAPE)) active.blur();
        else if (!active.takesTyping() && (GWindow.keyDown(GWindow.KEY_ENTER) || GWindow.keyDown(GWindow.KEY_SPACE))) active.click();
    }

    // ----------------------------------
    // Updates
    // ----------------------------------

    @doc "(hidden)"
    static time lastUpdate;

    @doc "Update function to call every frame (Text.update() calls it too)"
    fun static void update() {
        if (now == lastUpdate) return;
        now => lastUpdate;

        // Let go of a button that has left the scene, its scope, or turned off
        if (active != null && !canFocus(active)) active.blur();
        isTyping() => int wasTyping;

        pointer();
        keys();

        // Keep other keys silent through the frame typing ends (so Enter or Escape doesn't also reach Keyboard)
        wasTyping || isTyping() => Chodash.isTyping;
    }
}
