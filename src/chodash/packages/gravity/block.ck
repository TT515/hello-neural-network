@import "collider.ck"

@doc "A GravityBlock does not move (ground, walls, platforms, triggers, etc.)"
public class GravityBlock extends GravityCollider {

    @doc "The object of the block (the hitbox follows its world position)."
    GGen @ ggen;

    @doc "The size of the hitbox (not scaled with the object)."
    vec3 size;

    @doc "The offset of the hitbox from the object."
    vec3 offset;

    @doc "Construct a block from an object and the size of its hitbox."
    fun @construct(GGen ggen, vec3 size) { ggen @=> this.ggen; size => this.size; }

    @doc "Construct a block from an object and the 2D size of its hitbox (1 unit deep)."
    fun @construct(GGen ggen, vec2 size) { this(ggen, @(size.x, size.y, 1)); }

    @doc "Whether bodies can jump up through the block from below."
    int isOneWay;

    @doc "Let bodies jump up through the block from below (or not)."
    fun void oneWay(int isOneWay) { isOneWay => this.isOneWay; }

    @doc "Return the hitbox in world space."
    fun GravityBox box() { return new GravityBox(ggen.posWorld() + offset, size * 0.5); }

    @doc "Return true if the hitbox overlaps a box."
    fun int overlaps(GravityBox other) { return box().overlaps(other); }

    @doc "Return true if a collision occurs when moving from prev to next (one-way blocks only stop boxes landing from above)."
    fun int blocks(GravityBox prev, GravityBox next) {
        if (isTrigger || !overlaps(next)) return false;
        if (!isOneWay) return true;
        return next.bottom() < prev.bottom() && prev.bottom() >= box().top() - 0.001;
    }
}
