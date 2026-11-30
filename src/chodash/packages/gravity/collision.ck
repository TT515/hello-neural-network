@import "collider.ck"

@doc "A GravityCollision captures the direction of the impact"
public class GravityCollision {

    @doc "The collider that was hit."
    GravityCollider @ collider;

    @doc "The direction of the impact, pointing away from the collider (e.g. (0, 1, 0) when landing on a floor)."
    vec3 normal;

    @doc "Construct a collision with a collider and normal."
    fun @construct(GravityCollider collider, vec3 normal) { collider @=> this.collider; normal => this.normal; }
}
