@import "../../core/index.ck"

@doc "A CameraRig moves any GCamera by script (following, framing, bounds, shake, and pixel snapping)"
public class CameraRig {

    // Every rig (so Camera.update can move them each frame)
    @doc "(hidden)"
    static CameraRig @ rigs[0];

    @doc "The camera moved by the rig."
    GCamera @ camera;

    @doc "Construct a rig that moves a camera."
    fun @construct(GCamera camera) { camera @=> this.camera; rigs << this; }

    // ----------------------------------
    // Current Camera Target
    // ----------------------------------

    @doc "The objects to follow (one to follow it, several to keep them all in view)."
    GGen @ targets[0];

    // Whether the rig keeps several objects in view (set it through frame)
    @doc "(hidden)"
    int isFraming;

    // Padding around the framed objects (set it through frame)
    @doc "(hidden)"
    float framePadding;

    // Offset from the target (captured from the current framing unless set, and centered when framing)
    @doc "(hidden)"
    vec3 followOffset;

    // Whether the offset is set (or captured on the first follow)
    @doc "(hidden)"
    int hasOffset;

    // Size of the dead zone (set it through deadzone)
    @doc "(hidden)"
    vec2 deadzoneSize;

    // Size of the lookahead (set it through lookahead)
    @doc "(hidden)"
    vec2 lookaheadSize;

    // Seconds to catch up, 0 to snap (set it through smoothing)
    @doc "(hidden)"
    0.15 => float smoothTime;

    @doc "Follow one object, keeping the current framing (and return the rig for chaining)."
    fun CameraRig follow(GGen target) {
        targets.clear();
        targets << target;
        false => isFraming;
        return this;
    }

    @doc "Keep several objects in view, zooming out as they spread apart, with padding in world units (and return the rig for chaining)."
    fun CameraRig frame(GGen objects[], float padding) {
        targets.clear();
        for (GGen object : objects) targets << object;
        true => isFraming;
        padding => framePadding;
        return this;
    }

    @doc "Stop following, leaving the camera where it is (and return the rig for chaining)."
    fun CameraRig unfollow() { targets.clear(); false => isFraming; return this; }

    @doc "Set the offset from the target, otherwise captured from the current framing (and return the rig for chaining)."
    fun CameraRig offset(vec3 o) { o => followOffset; true => hasOffset; return this; }

    @doc "Set the 2D offset from the target, keeping the depth of the offset (and return the rig for chaining)."
    fun CameraRig offset(vec2 o) { return offset(@(o.x, o.y, followOffset.z)); }

    @doc "Set the size of the dead zone, how far the target can move from the center without moving the camera (and return the rig for chaining)."
    fun CameraRig deadzone(vec2 size) { size => deadzoneSize; return this; }

    @doc "Set how far the camera moves in the direction the target is moving (and return the rig for chaining)."
    fun CameraRig lookahead(vec2 size) { size => lookaheadSize; return this; }

    @doc "Set the seconds the camera takes to catch up, 0 to snap (and return the rig for chaining)."
    fun CameraRig smoothing(float seconds) { Math.max(0, seconds) => smoothTime; return this; }

    @doc "Jump straight to the target on the next update, e.g. after a level loads (and return the rig for chaining)."
    fun CameraRig snap() { true => isSnapping; return this; }

    // ----------------------------------
    // Bounds
    // ----------------------------------

    // Lower corner of the bounds (set it through bounds)
    @doc "(hidden)"
    vec2 boundsMin;

    // Upper corner of the bounds (set it through bounds)
    @doc "(hidden)"
    vec2 boundsMax;

    // Whether the view is kept inside the bounds (set it through bounds and unbound)
    @doc "(hidden)"
    int hasBounds;

    @doc "Keep the view inside a rectangle, e.g. the edges of a level (and return the rig for chaining)."
    fun CameraRig bounds(vec2 min, vec2 max) { min => boundsMin; max => boundsMax; true => hasBounds; return this; }

    @doc "Stop keeping the view inside the bounds (and return the rig for chaining)."
    fun CameraRig unbound() { false => hasBounds; return this; }

    // ----------------------------------
    // Shake
    // ----------------------------------

    @doc "The impact of the shake (0 to 1, added by shake and fading on its own)."
    float impact;

    // Largest shake offset (set it through shakeAmount)
    @doc "(hidden)"
    @(0.5, 0.5) => vec2 shakeSize;

    // Impact lost per second (set it through shakeFade)
    @doc "(hidden)"
    1.5 => float shakeDecay;

    // Speed of the wobble (set it through shakeSpeed)
    @doc "(hidden)"
    25 => float shakeFrequency;

    // Time into the shake (moves through the noise)
    @doc "(hidden)"
    float shakeTime;

    @doc "Add an impact that fades out over time (bigger hits shake more) (and return the rig for chaining)."
    fun CameraRig shake(float amount) {
        if (targets.size() == 0 && impact <= 0) { camera.posWorld() => focus; true => hasFocus; }
        Math.clampf(impact + amount, 0, 1) => impact;
        return this;
    }

    @doc "Set the largest shake offset in world units (and return the rig for chaining)."
    fun CameraRig shakeAmount(vec2 size) { size => shakeSize; return this; }

    @doc "Set how fast the impact fades per second (and return the rig for chaining)."
    fun CameraRig shakeFade(float perSecond) { Math.max(0, perSecond) => shakeDecay; return this; }

    @doc "Set how fast the shake wobbles (and return the rig for chaining)."
    fun CameraRig shakeSpeed(float frequency) { Math.max(0, frequency) => shakeFrequency; return this; }

    // ----------------------------------
    // Pixel Snapping
    // ----------------------------------

    // Pixels per world unit, 0 is off (set it through pixelSnap)
    @doc "(hidden)"
    int pixelsPerUnit;

    @doc "Snap the camera to a pixel grid for crisp pixel art, in pixels per world unit, 0 to turn off (and return the rig for chaining)."
    fun CameraRig pixelSnap(int ppu) { Math.max(0, ppu) => pixelsPerUnit; return this; }

    // ----------------------------------
    // Rig Updates
    // ----------------------------------

    // Position of the camera before shake
    @doc "(hidden)"
    vec3 focus;

    // Whether the focus is captured
    @doc "(hidden)"
    int hasFocus;

    // Center of the targets on the last frame (to find how fast they move)
    @doc "(hidden)"
    vec3 lastCenter;

    // Whether the last center is captured
    @doc "(hidden)"
    int hasLast;

    // Current lookahead (eased toward the direction of motion)
    @doc "(hidden)"
    vec2 lead;

    // Whether to jump to the target on the next update (set it through snap)
    @doc "(hidden)"
    int isSnapping;

    // Whether the rig shook on the last frame (so the camera settles back after)
    @doc "(hidden)"
    int wasShaking;

    @doc "Move the camera for a frame, in seconds (Camera.update calls this for every rig)."
    fun void update(float dt) {
        if (dt <= 0) return;

        // Leave the camera alone if there is nothing to follow or shake
        if (targets.size() == 0 && impact <= 0) {
            if (wasShaking) { camera.posWorld(focus); false => wasShaking; }
            false => hasLast;
            return;
        }
        if (!hasFocus) { camera.posWorld() => focus; true => hasFocus; }

        // Follow, frame, and keep inside the bounds
        if (targets.size() > 0) move(dt);
        if (hasBounds) clamp();

        // Add the shake on top (fading the impact)
        vec3 shakeOffset;
        if (impact > 0) {
            dt +=> shakeTime;
            impact * impact => float strength;
            shakeTime * shakeFrequency => float t;
            @(Chomath.noise(t, 0.5) * shakeSize.x * strength, Chomath.noise(t, 10.5) * shakeSize.y * strength, 0) => shakeOffset;
            Math.max(0, impact - shakeDecay * dt) => impact;
            true => wasShaking;
        }

        // Snap to the pixel grid and move the camera
        focus + shakeOffset => vec3 final;
        if (pixelsPerUnit > 0) {
            Math.round(final.x * pixelsPerUnit) / pixelsPerUnit => final.x;
            Math.round(final.y * pixelsPerUnit) / pixelsPerUnit => final.y;
        }
        camera.posWorld(final);
    }

    // Move the focus toward the targets (with the dead zone, lookahead, framing, and smoothing)
    @doc "(hidden)"
    fun void move(float dt) {
        center() => vec3 c;
        if (!hasOffset) {
            camera.posWorld() - c => followOffset;
            if (isFraming) { 0 => followOffset.x; 0 => followOffset.y; }
            true => hasOffset;
        }

        // Lead in the direction the target is moving
        @(0, 0) => vec2 goalLead;
        if (hasLast) {
            (c - lastCenter) / dt => vec3 v;
            if (Math.fabs(v.x) > 0.01) Math.sgn(v.x) * lookaheadSize.x => goalLead.x;
            if (Math.fabs(v.y) > 0.01) Math.sgn(v.y) * lookaheadSize.y => goalLead.y;
        }
        c => lastCenter;
        true => hasLast;
        blend(dt) => float alpha;
        lead + (goalLead - lead) * alpha => lead;
        c + followOffset + @(lead.x, lead.y, 0) => vec3 goal;

        // Only move once the target leaves the dead zone around the focus
        goal.x - focus.x => float dx;
        goal.y - focus.y => float dy;
        if (Math.fabs(dx) <= deadzoneSize.x) focus.x => goal.x;
        else goal.x - Math.sgn(dx) * deadzoneSize.x => goal.x;
        if (Math.fabs(dy) <= deadzoneSize.y) focus.y => goal.y;
        else goal.y - Math.sgn(dy) * deadzoneSize.y => goal.y;

        // Zoom out to fit every target when framing
        if (isFraming) zoom(c, alpha) => goal.z;

        // Ease toward the goal (or jump straight there when snapping)
        if (isSnapping) { goal => focus; false => isSnapping; @(goalLead.x, goalLead.y) => lead; }
        else focus + (goal - focus) * alpha => focus;
    }

    // Keep the view inside the bounds (centering it if the bounds are smaller than the view)
    @doc "(hidden)"
    fun void clamp() {
        halfView() => vec2 half;
        if (boundsMax.x - boundsMin.x <= 2 * half.x) (boundsMin.x + boundsMax.x) / 2 => focus.x;
        else Math.clampf(focus.x, boundsMin.x + half.x, boundsMax.x - half.x) => focus.x;
        if (boundsMax.y - boundsMin.y <= 2 * half.y) (boundsMin.y + boundsMax.y) / 2 => focus.y;
        else Math.clampf(focus.y, boundsMin.y + half.y, boundsMax.y - half.y) => focus.y;
    }

    // Zoom to fit the targets (changing the view size, or the distance for perspective), returning the z to use
    @doc "(hidden)"
    fun float zoom(vec3 c, float alpha) {
        c => vec3 lo;
        c => vec3 hi;
        for (GGen target : targets) {
            target.posWorld() => vec3 p;
            Math.min(lo.x, p.x) => lo.x; Math.min(lo.y, p.y) => lo.y;
            Math.max(hi.x, p.x) => hi.x; Math.max(hi.y, p.y) => hi.y;
        }
        (hi.y - lo.y) / 2 + framePadding => float halfH;
        ((hi.x - lo.x) / 2 + framePadding) / camera.aspect() => float halfW;
        Math.max(halfH, halfW) => float needed;
        if (camera.mode() == 1) {
            camera.viewSize() + (2 * needed - camera.viewSize()) * alpha => float size;
            camera.viewSize(isSnapping ? 2 * needed : size);
            return c.z + followOffset.z;
        }
        return c.z + needed / Math.tan(camera.fov() / 2);
    }

    // Return the center of the targets
    @doc "(hidden)"
    fun vec3 center() {
        vec3 sum;
        for (GGen target : targets) target.posWorld() +=> sum;
        return sum / targets.size();
    }

    // Return half the size of the view at the targets (or at z = 0)
    @doc "(hidden)"
    fun vec2 halfView() {
        0.0 => float halfH;
        if (camera.mode() == 1) camera.viewSize() / 2 => halfH;
        else {
            targets.size() > 0 ? center().z : 0.0 => float plane;
            Math.fabs(focus.z - plane) * Math.tan(camera.fov() / 2) => halfH;
        }
        return @(halfH * camera.aspect(), halfH);
    }

    // Return how far to ease this frame (the same feel at any frame rate)
    @doc "(hidden)"
    fun float blend(float dt) {
        if (smoothTime <= 0) return 1;
        return 1 - Math.exp(-dt / smoothTime);
    }
}
