@doc "A GravityBox is an axis-aligned box in world space (center + half size)"
public class GravityBox {

    @doc "The center of the box."
    vec3 center;

    @doc "Half the size of the box along each axis."
    vec3 half;

    @doc "Construct a box from a center and half size."
    fun @construct(vec3 center, vec3 half) { center => this.center; half => this.half; }

    // Gate z-axis (set by Gravity.use2D)
    @doc "(hidden)"
    false => static int is2D;

    @doc "Return the left edge of the box (lowest x)."
    fun float left() { return center.x - half.x; }

    @doc "Return the right edge of the box (highest x)."
    fun float right() { return center.x + half.x; }

    @doc "Return the bottom edge of the box (lowest y)."
    fun float bottom() { return center.y - half.y; }

    @doc "Return the top edge of the box (highest y)."
    fun float top() { return center.y + half.y; }

    @doc "Return the back edge of the box (lowest z)."
    fun float back() { return center.z - half.z; }

    @doc "Return the front edge of the box (highest z)."
    fun float front() { return center.z + half.z; }

    @doc "Return a copy of the box moved by a delta."
    fun GravityBox moved(vec3 delta) { return new GravityBox(center + delta, half); }

    @doc "Return true if the boxes overlap (touching edges do not count)."
    fun int overlaps(GravityBox other) {
        if (Math.fabs(center.x - other.center.x) >= half.x + other.half.x) return false;
        if (Math.fabs(center.y - other.center.y) >= half.y + other.half.y) return false;
        if (!is2D && Math.fabs(center.z - other.center.z) >= half.z + other.half.z) return false;
        return true;
    }

    @doc "Return true if the box contains a point."
    fun int contains(vec3 point) {
        if (Math.fabs(point.x - center.x) > half.x) return false;
        if (Math.fabs(point.y - center.y) > half.y) return false;
        if (!is2D && Math.fabs(point.z - center.z) > half.z) return false;
        return true;
    }
}
