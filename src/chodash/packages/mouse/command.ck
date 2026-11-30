@import "../../core/command.ck"
@import "drag.ck"

@doc "A MouseCommand is a Chommand with mouse callbacks (clicks, hovers, drags, and drops)"
public class MouseCommand extends Chommand {

    // OVERRIDE THESE METHODS (clicks and hovers)

    @doc "(OVERRIDE) The function called when the button is released over the target it was pressed on (and the press did not become a drag)."
    fun void click(MouseTarget target) {}

    @doc "(OVERRIDE) The function called on the second of two clicks in a row on the target (after its click)."
    fun void doubleClick(MouseTarget target) {}

    @doc "(OVERRIDE) The function called when the cursor starts hovering over the target."
    fun void hoverEnter(MouseTarget target) {}

    @doc "(OVERRIDE) The function called when the cursor stops hovering over the target."
    fun void hoverLeave(MouseTarget target) {}

    // OVERRIDE THESE METHODS (drag sources)

    @doc "(OVERRIDE) The function called when a drag starts (once the cursor moves past the drag threshold)."
    fun void dragStart(MouseDrag drag) {}

    @doc "(OVERRIDE) The function called every frame while the drag moves."
    fun void drag(MouseDrag drag) {}

    @doc "(OVERRIDE) The function called when the drag ends, whether it was dropped or cancelled (check drag.isDropped and drag.isCancelled)."
    fun void dragEnd(MouseDrag drag) {}

    // OVERRIDE THESE METHODS (drop zones)

    @doc "(OVERRIDE) Return true if this drop zone accepts the drag (e.g. by checking drag.type)."
    fun int accepts(MouseDrag drag) { return true; }

    @doc "(OVERRIDE) The function called when an accepted drag enters this drop zone."
    fun void dragEnter(MouseDrag drag) {}

    @doc "(OVERRIDE) The function called every frame while an accepted drag is over this drop zone."
    fun void dragOver(MouseDrag drag) {}

    @doc "(OVERRIDE) The function called when an accepted drag leaves this drop zone (or is cancelled over it)."
    fun void dragLeave(MouseDrag drag) {}

    @doc "(OVERRIDE) The function called when an accepted drag is dropped on this drop zone."
    fun void drop(MouseDrag drag) {}
}
