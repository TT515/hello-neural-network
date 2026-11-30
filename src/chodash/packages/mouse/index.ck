@import "../../core/index.ck"
@import "utils.ck"
@import "command.ck"
@import "target.ck"
@import "drag.ck"
@import "binding.ck"

@doc "Mouse class to bind commands to clicks, hovers, drags, drops, and scrolls"
public class Mouse {

    // ----------------------------------
    // Mouse Buttons
    // ----------------------------------

    @doc "The code for the left mouse button."
    MouseUtils.LEFT => static int LEFT;

    @doc "The code for the right mouse button."
    MouseUtils.RIGHT => static int RIGHT;

    @doc "Return true if a button is held down."
    fun static int isButtonHeld(int button) { return button == LEFT ? GWindow.mouseLeft() : GWindow.mouseRight(); }

    @doc "Return true if a button was pressed this frame."
    fun static int isButtonDown(int button) { return button == LEFT ? GWindow.mouseLeftDown() : GWindow.mouseRightDown(); }

    @doc "Return true if a button was released this frame."
    fun static int isButtonUp(int button) { return button == LEFT ? GWindow.mouseLeftUp() : GWindow.mouseRightUp(); }

    // ----------------------------------
    // Mouse Bindings
    // ----------------------------------

    @doc "The list of currently bound buttons (clicks and drags)."
    static MouseBinding buttons[0];

    @doc "The list of currently bound hovers."
    static MouseBinding hovers[0];

    @doc "The list of currently bound drop zones."
    static MouseBinding drops[0];

    @doc "The list of currently bound scrolls."
    static MouseBinding scrolls[0];

    @doc "(hidden)"
    fun static MouseBinding add(MouseBinding list[], MouseBinding binding){ list << binding; return binding; }

    @doc "Bind a MouseCommand to run whenever a button is pressed."
    fun static MouseBinding @ bind(MouseCommand command, int button) { return bind(command, button, (int held[0]), null, ""); }

    @doc "Bind a MouseCommand to run whenever a button is pressed within a given scope."
    fun static MouseBinding @ bind(MouseCommand command, int button, string scope) { return bind(command, button, (int held[0]), null, scope); }

    @doc "Bind a MouseCommand to run whenever a button is pressed over a target."
    fun static MouseBinding @ bind(MouseCommand command, int button, MouseTarget target) { return bind(command, button, (int held[0]), target, ""); }

    @doc "Bind a MouseCommand to run whenever a button is pressed over a target within a given scope."
    fun static MouseBinding @ bind(MouseCommand command, int button, MouseTarget target, string scope) { return bind(command, button, (int held[0]), target, scope); }

    @doc "Bind a MouseCommand to run whenever a button is pressed (along with other held keys) over a target within a given scope (use null for anywhere)."
    fun static MouseBinding @ bind(MouseCommand command, int button, int held[], MouseTarget target, string scope) { return add(buttons, new MouseBinding(command, button, held, target, scope)); }

    @doc "Bind a draggable MouseCommand to a button over a target."
    fun static MouseBinding @ bindDrag(MouseCommand command, int button, MouseTarget target) { return bindDrag(command, button, target, "", null, ""); }

    @doc "Bind a draggable MouseCommand to a button over a target within a given scope."
    fun static MouseBinding @ bindDrag(MouseCommand command, int button, MouseTarget target, string scope) { return bindDrag(command, button, target, "", null, scope); }

    @doc "Bind a draggable MouseCommand to a button over a target, carrying a payload (a type and an object)."
    fun static MouseBinding @ bindDrag(MouseCommand command, int button, MouseTarget target, string type, Object data) { return bindDrag(command, button, target, type, data, ""); }

    @doc "Bind a draggable MouseCommand to a button over a target, carrying a payload (a type and an object) within a given scope."
    fun static MouseBinding @ bindDrag(MouseCommand command, int button, MouseTarget target, string type, Object data, string scope) {
        bind(command, button, target, scope) @=> MouseBinding binding;
        true => binding.isDraggable;
        type => binding.type;
        data @=> binding.data;
        return binding;
    }

    @doc "Bind a MouseCommand to hovers over a target (hoverEnter and hoverLeave)."
    fun static MouseBinding @ bindHover(MouseCommand command, MouseTarget target) { return bindHover(command, target, ""); }

    @doc "Bind a MouseCommand to hovers over a target within a given scope."
    fun static MouseBinding @ bindHover(MouseCommand command, MouseTarget target, string scope) { return add(hovers, new MouseBinding(command, target, scope)); }

    @doc "Bind a MouseCommand as a drop zone over a target (accepts, dragEnter, dragOver, dragLeave, and drop)."
    fun static MouseBinding @ bindDrop(MouseCommand command, MouseTarget target) { return bindDrop(command, target, ""); }

    @doc "Bind a MouseCommand as a drop zone over a target within a given scope."
    fun static MouseBinding @ bindDrop(MouseCommand command, MouseTarget target, string scope) { return add(drops, new MouseBinding(command, target, scope)); }

    @doc "Bind a MouseCommand to the scroll wheel (calls move with the scroll each frame it changes)."
    fun static MouseBinding @ bindScroll(MouseCommand command) { return bindScroll(command, null, ""); }

    @doc "Bind a MouseCommand to the scroll wheel within a given scope."
    fun static MouseBinding @ bindScroll(MouseCommand command, string scope) { return bindScroll(command, null, scope); }

    @doc "Bind a MouseCommand to the scroll wheel over a target within a given scope (use null for anywhere)."
    fun static MouseBinding @ bindScroll(MouseCommand command, MouseTarget target, string scope) { return add(scrolls, new MouseBinding(command, target, scope)); }

    // ----------------------------------
    // Mouse Unbindings
    // ----------------------------------

    // Remove the binding from a list
    @doc "(hidden)"
    fun static void remove(MouseBinding list[], MouseBinding binding) {
        for (0 => int i; i < list.size(); i++) {
            if (list[i] == binding) { list.erase(i); break; }
        }
    }

    @doc "Unbind a binding (finishing any of its drags, hovers, and holds first)."
    fun static void unbind(MouseBinding binding) {
        if (binding == dragSource) endDrag(true);
        if (binding == dropZone) { null @=> dropZone; null @=> drag.over; binding.command.dragLeave(drag); }
        if (binding.isHovered) { false => binding.isHovered; binding.command.hoverLeave(binding.target); }
        if (binding.isHeld) binding.release();
        if (binding == lastClicked) null @=> lastClicked;
        remove(buttons, binding);
        remove(hovers, binding);
        remove(drops, binding);
        remove(scrolls, binding);
    }

    @doc "Unbind all buttons, hovers, drops, and scrolls."
    fun static void clear() {
        while (buttons.size() > 0) unbind(buttons[0]);
        while (hovers.size() > 0) unbind(hovers[0]);
        while (drops.size() > 0) unbind(drops[0]);
        while (scrolls.size() > 0) unbind(scrolls[0]);
    }

    // ----------------------------------
    // Mouse Holdings
    // ----------------------------------

    @doc "Return true if every held key of a binding is down."
    fun static int areKeysHeld(MouseBinding binding) {
        for (0 => int i; i < binding.held.size(); i++) {
            if (!GWindow.key(binding.held[i])) return false;
        }
        return true;
    }

    @doc "Return true if a drag is in progress."
    fun static int isDragging() { return drag != null; }

    // ----------------------------------
    // Mouse Utils
    // ----------------------------------

    // Return a copy of a list of bindings (so we can modify while iterating)
    @doc "(hidden)"
    fun static MouseBinding[] copy(MouseBinding list[]) {
        MouseBinding _list[0];
        for (0 => int i; i < list.size(); i++) _list << list[i];
        return _list;
    }

    @doc "Return every binding of a command (buttons, hovers, drops, and scrolls)."
    fun static MouseBinding[] find(MouseCommand command) {
        MouseBinding found[0];
        for (MouseBinding binding : buttons) if (binding.command == command) found << binding;
        for (MouseBinding binding : hovers) if (binding.command == command) found << binding;
        for (MouseBinding binding : drops) if (binding.command == command) found << binding;
        for (MouseBinding binding : scrolls) if (binding.command == command) found << binding;
        return found;
    }

    // Return the topmost target under the cursor (from a list of bindings)
    @doc "(hidden)"
    fun static MouseTarget @ topmost(MouseBinding list[]) {
        MouseTarget @ top;
        for (MouseBinding binding : list) {
            if (binding.target == null || !Chodash.isScopeActive(binding.scope)) continue;
            if (top != null && binding.target.layer < top.layer) continue;
            if (binding.target.contains()) binding.target @=> top;
        }
        return top;
    }

    // ----------------------------------
    // Mouse Detection
    // ----------------------------------

    // Activate all bindings when a button is pressed
    @doc "(hidden)"
    fun static void press(int button) {
        MouseBinding matches[0];
        MouseTarget @ top;

        // Find all bindings that match the button, scope, keys, and cursor
        for (MouseBinding binding : buttons) {
            if (binding.button != button || binding.isHeld) continue;
            if (!Chodash.isScopeActive(binding.scope) || !areKeysHeld(binding) || !binding.isInside()) continue;
            matches << binding;
            if (binding.target != null && (top == null || binding.target.layer >= top.layer)) binding.target @=> top;
        }

        // Find the best match (topmost target, then most keys held)
        -1 => int most;
        for (MouseBinding match : matches) {
            if (match.target == top && match.held.size() > most) match.held.size() => most;
        }

        // Activate all bindings with the best match
        for (MouseBinding match : matches) {
            if (match.target == top && match.held.size() == most) match.press();
        }
    }

    // Hold the binding and start or continue its drag
    @doc "(hidden)"
    fun static void hold(MouseBinding binding) {
        binding.hold();
        if (binding == dragSource) updateDrag();
        else if (binding.isDraggable && !binding.isDragged && drag == null) {
            if ((GWindow.mousePos() - binding.pressPos).magnitude() > dragThreshold) startDrag(binding);
        }
    }

    // Release the binding and finish its drag or click
    @doc "(hidden)"
    fun static void release(MouseBinding binding) {
        if (binding == dragSource) endDrag(false);
        else if (!binding.isDragged && binding.isInside()) click(binding);
        binding.release();
    }

    @doc "The most time between two clicks to count as a double click (default = 0.3 seconds)."
    0.3::second => static dur doubleClickTime;

    // The binding clicked last, and when (for double clicks)
    @doc "(hidden)"
    static MouseBinding @ lastClicked;

    @doc "(hidden)"
    static time lastClickTime;

    // Click a binding, and double click it on the second click in a row
    @doc "(hidden)"
    fun static void click(MouseBinding binding) {
        binding.command.click(binding.target);
        if (binding == lastClicked && now - lastClickTime < doubleClickTime) {
            null @=> lastClicked;
            binding.command.doubleClick(binding.target);
            return;
        }
        binding @=> lastClicked;
        now => lastClickTime;
    }

    // Enter and leave the topmost hovered target
    @doc "(hidden)"
    fun static void hover() {
        MouseTarget @ top;
        if (!isCaptured && drag == null) topmost(hovers) @=> top;
        for (MouseBinding binding : copy(hovers)) {
            binding.target == top && Chodash.isScopeActive(binding.scope) => int isHovered;
            if (isHovered && !binding.isHovered) { true => binding.isHovered; binding.command.hoverEnter(binding.target); }
            else if (!isHovered && binding.isHovered) { false => binding.isHovered; binding.command.hoverLeave(binding.target); }
        }
    }

    // Apply the scroll to every active binding
    @doc "(hidden)"
    fun static void scroll() {
        GWindow.scroll() => vec2 delta;
        if (isCaptured || delta.magnitude() == 0) return;
        for (MouseBinding binding : copy(scrolls)) {
            if (Chodash.isScopeActive(binding.scope) && binding.isInside()) binding.command.move(delta);
        }
    }

    // ----------------------------------
    // Mouse Dragging
    // ----------------------------------

    @doc "The drag in progress (or null)."
    static MouseDrag @ drag;

    // Binding the drag started from
    @doc "(hidden)"
    static MouseBinding @ dragSource;

    // Drop zone the drag is currently over
    @doc "(hidden)"
    static MouseBinding @ dropZone;

    @doc "How far (in pixels) the cursor must move before a press becomes a drag."
    4 => static float dragThreshold;

    // Start dragging the binding from where it was pressed
    @doc "(hidden)"
    fun static void startDrag(MouseBinding binding) {
        new MouseDrag @=> drag;
        binding @=> dragSource;

        // The press is now a drag, so none of the bindings it pressed will click
        for (MouseBinding held : buttons) if (held.isHeld && held.button == binding.button) true => held.isDragged;

        // Record the payload and starting positions
        binding.target @=> drag.source;
        binding.type => drag.type;
        binding.data @=> drag.data;
        binding.pressPos => drag.origin => drag.pos;
        @(0, 0, 0) => vec3 point;
        if (binding.target != null) {
            binding.target.ggen.posWorld() => point;
            binding.target.ggen.pos() => drag.sourcePos;
        }
        ChodashUtils.toWorld(drag.origin, point) => drag.worldOrigin => drag.world;

        // Start the drag and catch up to the cursor
        binding.command.dragStart(drag);
        if (drag != null) updateDrag();
    }

    // Move the drag and enter or leave drop zones
    @doc "(hidden)"
    fun static void updateDrag() {
        GWindow.mousePos() => vec2 pos;
        pos - drag.pos => drag.delta;
        pos => drag.pos;
        ChodashUtils.toWorld(pos, drag.worldOrigin) => vec3 world;
        world - drag.world => drag.worldDelta;
        world => drag.world;
        dragSource.command.drag(drag);
        if (drag == null) return;

        // Find the topmost drop zone that accepts the drag
        MouseBinding @ zone;
        for (MouseBinding binding : drops) {
            if (binding.target == null || binding.target == drag.source || !Chodash.isScopeActive(binding.scope)) continue;
            if (zone != null && binding.target.layer < zone.target.layer) continue;
            if (binding.target.contains() && binding.command.accepts(drag)) binding @=> zone;
        }

        // Leave the old drop zone and enter the new one
        if (zone != dropZone) {
            if (dropZone != null) dropZone.command.dragLeave(drag);
            zone @=> dropZone;
            if (zone != null) { zone.target @=> drag.over; zone.command.dragEnter(drag); }
            else null @=> drag.over;
        }
        if (dropZone != null) dropZone.command.dragOver(drag);
    }

    // Drop or cancel the drag and notify its source
    @doc "(hidden)"
    fun static void endDrag(int isCancelled) {
        if (drag == null) return;
        drag @=> MouseDrag ended;
        dragSource @=> MouseBinding source;
        dropZone @=> MouseBinding zone;
        null @=> drag;
        null @=> dragSource;
        null @=> dropZone;

        // Drop into the zone (or leave it if cancelled)
        isCancelled => ended.isCancelled;
        if (zone != null && !isCancelled) { true => ended.isDropped; zone.command.drop(ended); }
        else if (zone != null) zone.command.dragLeave(ended);
        source.command.dragEnd(ended);
    }

    @doc "Cancel the drag in progress (its source gets dragEnd with isCancelled set)."
    fun static void cancelDrag() { endDrag(true); }

    // ----------------------------------
    // Mouse Updates
    // ----------------------------------

    @doc "(hidden)"
    static time lastUpdate;

    // True while the UI has the mouse (so presses go to the UI instead)
    @doc "(hidden)"
    static int isCaptured;

    @doc "Update function to call every frame."
    fun static void update() {
        if (now == lastUpdate) return;
        now => lastUpdate;
        UI.wantCaptureMouse() => isCaptured;

        // Iterate over held buttons and apply the appropriate events
        for (MouseBinding binding : copy(buttons)) {
            if (!binding.isHeld) continue;
            if (isButtonHeld(binding.button)) hold(binding);
            else release(binding);
        }

        // Apply hovers and scrolls
        hover();
        scroll();

        // Press all buttons unless a UI event is being captured
        if (isCaptured) return;
        if (isButtonDown(LEFT)) press(LEFT);
        if (isButtonDown(RIGHT)) press(RIGHT);
    }
}
