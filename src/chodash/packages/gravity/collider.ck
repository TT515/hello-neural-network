@import "box.ck"

@doc "A GravityCollider is a generic object that collides (extend it for custom shapes, or use a GravityBlock)"
public class GravityCollider {

    @doc "Whether the collider is a trigger (triggers report overlaps but never block)."
    int isTrigger;

    // OVERRIDE THESE METHODS

    @doc "(OVERRIDE) Return true if the collider overlaps a box"
    fun int overlaps(GravityBox box) { return false; }

    @doc "(OVERRIDE) Return true if the collider stops a box moving from one place to another (solid colliders stop any box they overlap)"
    fun int blocks(GravityBox from, GravityBox to) { return !isTrigger && overlaps(to); }
}