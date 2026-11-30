@import "../../core/command.ck"
@import "body.ck"

// --------------------------------
// Movement Commands (General Purpose)
// --------------------------------

@doc "A GravityRunCommand runs a body left and right (axis-based, full speed in either direction)"
public class GravityRunCommand extends Chommand {

    @doc "The body to run."
    GravityBody @ body;

    @doc "The speed of the run (in world units per second)."
    6 => float speed;

    @doc "Construct a run command for a body at a speed."
    fun @construct(GravityBody body, float speed){ init("Run"); body @=> this.body; speed => this.speed; }

    @doc "Construct a run command for a body (at a speed of 6)."
    fun @construct(GravityBody body){ this(body, 6); }

    @doc "Run at full speed in the direction (or stop when it is zero)."
    fun void move(vec2 direction) { Math.sgn(direction.x) * speed => body.velocity.x; }
}

@doc "A GravityJumpCommand jumps a body (with a grace period after leaving the ground, and a cut on early release)"
public class GravityJumpCommand extends Chommand {

    @doc "The body to jump."
    GravityBody @ body;

    @doc "The speed of the jump (in world units per second)."
    12 => float speed;

    @doc "The grace period for jumping after leaving the ground (coyote time)."
    100::ms => dur coyote;

    @doc "The multiplier of the upward velocity on an early release (e.g. 0.5 to cut a tapped jump in half)."
    0.5 => float releaseDrop;

    @doc "Construct a jump command for a body with a speed, grace period, and release multiplier."
    fun @construct(GravityBody body, float speed, dur coyote, float releaseDrop){ init("Jump"); body @=> this.body; speed => this.speed; coyote => this.coyote; releaseDrop => this.releaseDrop; }

    @doc "Construct a jump command for a body with a speed and grace period."
    fun @construct(GravityBody body, float speed, dur coyote){ this(body, speed, coyote, 0.5); }

    @doc "Construct a jump command for a body with a speed."
    fun @construct(GravityBody body, float speed){ this(body, speed, 100::ms, 0.5); }

    @doc "Construct a jump command for a body (at a speed of 12)."
    fun @construct(GravityBody body){ this(body, 12, 100::ms, 0.5); }

    @doc "Jump if the body can."
    fun void run() { if (body.canJump(coyote)) body.jump(speed); }

    @doc "Cut the jump short if the body is still rising."
    fun void release(dur elapsed) { if (body.velocity.y > 0) releaseDrop *=> body.velocity.y; }
}
