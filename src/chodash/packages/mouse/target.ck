@import "../../core/utils.ck"

@doc "A MouseTarget is a rectangular hit region around a GGen"
public class MouseTarget {

    // ------------------------------------------
    // Object and size of the hit region (scaled with the object)
    // ------------------------------------------

    @doc "The object the hit region follows."
    GGen @ ggen;

    @doc "The size of the hit region (scaled with the object)."
    vec2 size;

    @doc "Construct a MouseTarget around an object."
    fun @construct(GGen ggen) { this(ggen, @(1, 1)); }

    @doc "Construct a MouseTarget around an object with a size."
    fun @construct(GGen ggen, vec2 size) { ggen @=> this.ggen; size => this.size; }

    // ------------------------------------------
    // Optional layer (higher layers are hit first)
    // ------------------------------------------

    @doc "The layer of the target (higher layers are hit first when targets overlap)."
    int layer;

    @doc "Construct a MouseTarget around an object with a layer."
    fun @construct(GGen ggen, int layer) { this(ggen, @(1, 1), layer); }

    @doc "Construct a MouseTarget around an object with a size and a layer."
    fun @construct(GGen ggen, vec2 size, int layer) { this(ggen, size); layer => this.layer; }

    @doc "Return the cursor position on the plane of the target."
    fun vec3 cursor() { return ChodashUtils.cursor(ggen.posWorld()); }

    @doc "Return true if the cursor is inside the target."
    fun int contains() {
        cursor() - ggen.posWorld() => vec3 offset;
        ggen.scaWorld() => vec3 scale;
        Math.fabs(offset.dot(GG.camera().right())) => float x;
        Math.fabs(offset.dot(GG.camera().up())) => float y;
        return x <= size.x * scale.x / 2 && y <= size.y * scale.y / 2;
    }
}
