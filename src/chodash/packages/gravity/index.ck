@import "box.ck"
@import "collider.ck"
@import "collision.ck"
@import "body.ck"
@import "block.ck"
@import "commands.ck"

@doc "Gravity class to move bodies through a world of colliders (platformers, top-down games, and simple 3D)"
public class Gravity {

    // ----------------------------------
    // World Settings
    // ----------------------------------

    @doc "The gravity of the world (e.g. @(0, 0, 0) for a top-down game)."
    @(0, -25, 0) => static vec3 gravity;

    @doc "Set the gravity of the world from a 2D vector."
    fun static void setGravity(vec2 g) { @(g.x, g.y, 0) => gravity; }

    @doc "Set the gravity of the world."
    fun static void setGravity(vec3 g) { g => gravity; }

    @doc "Turn 2D mode on or off (2D mode ignores depth entirely: no z motion, no z in overlaps)."
    fun static void use2D(int on) { on => GravityBox.is2D; }

    @doc "Return true if 2D mode is on."
    fun static int is2D() { return GravityBox.is2D; }

    @doc "The longest physics step in seconds (frames are split into equal steps no longer than this)."
    1.0 / 120 => static float maxStep;

    // ----------------------------------
    // World Objects
    // ----------------------------------

    @doc "The list of bodies in the world."
    static GravityBody bodies[0];

    @doc "The list of colliders in the world."
    static GravityCollider colliders[0];

    @doc "Add a body to the world (and return it)."
    fun static GravityBody add(GravityBody body) { if (indexOf(bodies, body) < 0) bodies << body; return body; }

    @doc "Add a collider to the world (and return it)."
    fun static GravityCollider add(GravityCollider collider) { if (indexOf(colliders, collider) < 0) colliders << collider; return collider; }

    @doc "Remove a body from the world (and exit its triggers)."
    fun static void remove(GravityBody body) {
        indexOf(bodies, body) => int index;
        if (index < 0) return;
        bodies.erase(index);
        while (body.touching.size() > 0) {
            body.touching[0] @=> GravityCollider trigger;
            body.touching.erase(0);
            body.exit(trigger);
        }
    }

    @doc "Remove a collider from the world (and exit any bodies inside it)."
    fun static void remove(GravityCollider collider) {
        indexOf(colliders, collider) => int index;
        if (index < 0) return;
        colliders.erase(index);
        for (GravityBody body : copy(bodies)) {
            indexOf(body.touching, collider) => int touch;
            if (touch > -1) { body.touching.erase(touch); body.exit(collider); }
        }
    }

    @doc "Remove every body and collider."
    fun static void clear() {
        while (bodies.size() > 0) remove(bodies[0]);
        while (colliders.size() > 0) remove(colliders[0]);
    }

    // ----------------------------------
    // World Queries
    // ----------------------------------

    @doc "Return the first collider that blocks a move (or null)."
    fun static GravityCollider @ blocker(GravityBox from, GravityBox to) {
        for (GravityCollider collider : colliders) if (collider.blocks(from, to)) return collider;
        return null;
    }

    @doc "Return true if a box overlaps any solid collider."
    fun static int isSolid(GravityBox box) {
        for (GravityCollider collider : colliders) if (!collider.isTrigger && collider.overlaps(box)) return true;
        return false;
    }

    @doc "Return true if a point is inside any solid collider."
    fun static int isSolidAt(vec3 point) { return isSolid(new GravityBox(point, @(0.001, 0.001, 0.001))); }

    // ----------------------------------
    // World Utils
    // ----------------------------------

    // Return the index of a body in a list (or -1)
    @doc "(hidden)"
    fun static int indexOf(GravityBody list[], GravityBody body) {
        for (0 => int i; i < list.size(); i++) if (list[i] == body) return i;
        return -1;
    }

    // Return the index of a collider in a list (or -1)
    @doc "(hidden)"
    fun static int indexOf(GravityCollider list[], GravityCollider collider) {
        for (0 => int i; i < list.size(); i++) if (list[i] == collider) return i;
        return -1;
    }

    // Return a copy of a list of bodies (so we can modify while iterating)
    @doc "(hidden)"
    fun static GravityBody[] copy(GravityBody list[]) { GravityBody _list[0]; for (GravityBody body : list) _list << body; return _list; }

    // Return a copy of a list of colliders (so we can modify while iterating)
    @doc "(hidden)"
    fun static GravityCollider[] copy(GravityCollider list[]) { GravityCollider _list[0]; for (GravityCollider collider : list) _list << collider; return _list; }

    // Return a vector along a single axis (0 = x, 1 = y, 2 = z)
    @doc "(hidden)"
    fun static vec3 along(int axis, float distance) {
        if (axis == 0) return @(distance, 0, 0);
        if (axis == 1) return @(0, distance, 0);
        return @(0, 0, distance);
    }

    // Return the component of a vector along a single axis
    @doc "(hidden)"
    fun static float component(vec3 v, int axis) {
        if (axis == 0) return v.x;
        if (axis == 1) return v.y;
        return v.z;
    }

    // Return the direction that gravity pulls along y (0 for top-down)
    @doc "(hidden)"
    fun static float down() {
        if (gravity.y < 0) return -1;
        if (gravity.y > 0) return 1;
        return 0;
    }

    // ----------------------------------
    // Body Movement
    // ----------------------------------

    // Move the body along one axis and stop at the first collider
    @doc "(hidden)"
    fun static void moveAxis(GravityBody body, int axis, float distance) {
        if (distance == 0) return;

        // Bodies already stuck inside a collider can move freely (e.g. spawned inside a wall)
        body.box() @=> GravityBox from;
        if (blocker(from, from) != null) { body.move(along(axis, distance)); return; }

        // Split long moves so fast bodies can't pass through thin colliders
        Math.max(0.01, component(from.half, axis)) => float reach;
        Math.max(1, Math.ceil(Math.fabs(distance) / reach)) $ int => int chunks;
        distance / chunks => float chunk;

        for (0 => int i; i < chunks; i++) {
            body.box() @=> from;
            blocker(from, from.moved(along(axis, chunk))) @=> GravityCollider collider;
            if (collider == null) { body.move(along(axis, chunk)); continue; }

            // Find how far the body can move before touching the collider
            0.0 => float lo;
            1.0 => float hi;
            repeat (12) {
                (lo + hi) / 2 => float mid;
                if (blocker(from, from.moved(along(axis, chunk * mid))) == null) mid => lo;
                else mid => hi;
            }
            body.move(along(axis, chunk * lo));
            hit(body, axis, chunk, collider);
            return;
        }
    }

    // Stop the body along the axis and report walls and ceilings
    @doc "(hidden)"
    fun static void hit(GravityBody body, int axis, float distance, GravityCollider collider) {
        if (axis == 0) 0 => body.velocity.x;
        if (axis == 1) 0 => body.velocity.y;
        if (axis == 2) 0 => body.velocity.z;
        along(axis, distance > 0 ? -1 : 1) => vec3 normal;
        if (axis == 1 && down() != 0 && normal.y == -down()) return;
        body.collide(new GravityCollision(collider, normal));
    }

    // Update whether the body is standing on the ground
    @doc "(hidden)"
    fun static void ground(GravityBody body, float dt) {
        body.isGrounded => int wasGrounded;
        null @=> GravityCollider floor;
        if (down() != 0 && body.velocity.y * down() >= 0) {
            body.box() @=> GravityBox box;
            blocker(box, box.moved(@(0, down() * 0.01, 0))) @=> floor;
        }
        floor != null => body.isGrounded;

        // Land or leave the ground
        if (body.isGrounded) {
            0 => body.airTime;
            if (!wasGrounded) { false => body.hasJumped; body.land(new GravityCollision(floor, @(0, -down(), 0))); }
        }
        else {
            dt +=> body.airTime;
            if (wasGrounded) body.leave();
        }
    }

    // Enter and exit the triggers that the body overlaps
    @doc "(hidden)"
    fun static void trigger(GravityBody body) {
        body.box() @=> GravityBox box;
        for (GravityCollider collider : copy(colliders)) {
            if (!collider.isTrigger) continue;
            collider.overlaps(box) => int isInside;
            indexOf(body.touching, collider) => int index;
            if (isInside && index < 0) { body.touching << collider; body.enter(collider); }
            else if (!isInside && index > -1) { body.touching.erase(index); body.exit(collider); }
        }
    }

    // ----------------------------------
    // World Updates
    // ----------------------------------

    @doc "Advance every body by a time step in seconds (e.g. to skip ahead)."
    fun static void step(float dt) {
        for (GravityBody body : copy(bodies)) {
            if (indexOf(bodies, body) < 0) continue;

            // Apply gravity (and limit the fall speed)
            gravity * body.gravityScale * dt +=> body.velocity;
            if (down() != 0 && body.velocity.y * down() > body.terminalVelocity) body.terminalVelocity * down() => body.velocity.y;
            if (is2D()) 0 => body.velocity.z;

            // Move one axis at a time so bodies slide along walls
            moveAxis(body, 0, body.velocity.x * dt);
            moveAxis(body, 1, body.velocity.y * dt);
            if (!is2D()) moveAxis(body, 2, body.velocity.z * dt);

            // Update the ground and triggers
            ground(body, dt);
            trigger(body);
        }
    }

    @doc "(hidden)"
    static time lastUpdate;

    @doc "Update function to call every frame (split into equal steps no longer than maxStep)."
    fun static void update() {
        if (now == lastUpdate) return;
        now => lastUpdate;
        Math.min(GG.dt(), 0.1) => float dt;
        if (dt <= 0) return;
        Math.ceil(dt / maxStep) $ int => int steps;
        repeat (steps) step(dt / steps);
    }
}
