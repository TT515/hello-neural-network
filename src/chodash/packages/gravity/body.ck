@import "box.ck"
@import "collider.ck"
@import "collision.ck"

@doc "A GravityBody is a moving box affected by gravity (players, enemies, items)"
public class GravityBody {

    @doc "The object moved by the body."
    GGen @ ggen;

    @doc "The size of the hitbox (not scaled with the object)."
    vec3 size;

    @doc "Construct a body from an object and the size of its hitbox."
    fun @construct(GGen ggen, vec3 size) { ggen @=> this.ggen; size => this.size; }

    @doc "Construct a body from an object and the 2D size of its hitbox (1 unit deep)."
    fun @construct(GGen ggen, vec2 size) { this(ggen, @(size.x, size.y, 1)); }

    @doc "The offset of the hitbox from the object (optional, e.g. so only the bottom half collides)."
    vec3 offset;

    @doc "The velocity of the body (in world units per second)."
    vec3 velocity;

    @doc "The multiplier of gravity on the body (e.g. 0 to float, 2 to fall faster)."
    1 => float gravityScale;

    @doc "The fastest the body can fall (in world units per second)."
    50 => float terminalVelocity;

    @doc "Whether the body is standing on the ground."
    int isGrounded;

    @doc "Whether the body has jumped since it last landed."
    int hasJumped;

    @doc "The time the body has been in the air (in seconds)."
    float airTime;

    @doc "Return true if the body is on the ground, or left it without jumping within a grace period (coyote time)."
    fun int canJump(dur coyote) { return isGrounded || (!hasJumped && airTime <= coyote / second); }

    @doc "Jump at a speed (setting the vertical velocity)."
    fun void jump(float speed) { speed => velocity.y; true => hasJumped; }

    @doc "The triggers that the body is currently inside."
    GravityCollider touching[0];

    @doc "Return the hitbox in world space."
    fun GravityBox box() { return new GravityBox(ggen.posWorld() + offset, size * 0.5); }

    @doc "Move the object by a delta in world space (without checking for collisions)."
    fun void move(vec3 delta) { ggen.posWorld(ggen.posWorld() + delta); }

    // OVERRIDE THESE METHODS

    @doc "(OVERRIDE) The function called when the body lands on the ground"
    fun void land(GravityCollision hit) {}

    @doc "(OVERRIDE) The function called when the body leaves the ground"
    fun void leave() {}

    @doc "(OVERRIDE) The function called when the body hits a wall or ceiling"
    fun void collide(GravityCollision hit) {}

    @doc "(OVERRIDE) The function called when the body enters a trigger"
    fun void enter(GravityCollider trigger) {}

    @doc "(OVERRIDE) The function called when the body exits a trigger"
    fun void exit(GravityCollider trigger) {}
}
