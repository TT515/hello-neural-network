@import "target.ck"

@doc "A MouseDrag keeps track of a drag in progress (like HTML DataTransfer)"
public class MouseDrag {

    // ------------------------------------------
    // Targets being dragged from and over
    // ------------------------------------------

    @doc "The target the drag started from."
    MouseTarget @ source;

    @doc "The drop zone target the drag is currently over (or null)."
    MouseTarget @ over;

    // ------------------------------------------
    // Optional payload (e.g. an "item" type with an item object)
    // ------------------------------------------

    @doc "The (optional) type of the payload, for drop zones to check (e.g. 'item')."
    string type;

    @doc "The (optional) payload object carried by the drag."
    Object @ data;

    // ------------------------------------------
    // Screen positions of the drag
    // ------------------------------------------

    @doc "The screen position where the drag started."
    vec2 origin;

    @doc "The current screen position of the drag."
    vec2 pos;

    @doc "How far the drag moved on screen since the last frame."
    vec2 delta;

    // ------------------------------------------
    // World positions of the drag
    // ------------------------------------------

    @doc "The world position where the drag started (same z-axis as source)."
    vec3 worldOrigin;

    @doc "The current world position of the drag (same z-axis as source)."
    vec3 world;

    @doc "How far the drag moved in the world since the last frame (e.g. to move the dragged object)."
    vec3 worldDelta;

    @doc "Return the current world position of the drag."
    fun vec3 posWorld() { return world; }

    @doc "The position of the source object when the drag started (e.g. to snap it back)."
    vec3 sourcePos;

    // ------------------------------------------
    // Outcome of the drag
    // ------------------------------------------

    @doc "True if the drag was dropped on a drop zone that accepted it."
    int isDropped;

    @doc "True if the drag was cancelled (e.g. by Mouse.cancelDrag or unbinding)."
    int isCancelled;
}
