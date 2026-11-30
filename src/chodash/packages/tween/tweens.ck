@import "tween.ck"

// --------------------------------
// Transform Tweens
// --------------------------------

@doc "A TweenMove moves an object to a position (see Tween.move)"
public class TweenMove extends TweenTrack {

    // Position at the start
    @doc "(hidden)"
    vec3 from;

    @doc "The position to move to."
    vec3 to;

    @doc "Construct a move of an object to a position (play it with Tween.play, or add it to a TweenAnimation)."
    fun @construct(GGen target, vec3 to, dur duration, int ease) { init(duration, ease); target @=> this.target; "move" => kind; to => this.to; }

    // Capture the position at the start
    @doc "(hidden)"
    fun void start() { target.pos() => from; }

    // Move between the positions
    @doc "(hidden)"
    fun void apply(float t) { target.pos(from + (to - from) * t); }
}

@doc "A TweenScale scales an object to a size (see Tween.scale)"
public class TweenScale extends TweenTrack {

    // Scale at the start
    @doc "(hidden)"
    vec3 from;

    @doc "The scale to change to."
    vec3 to;

    @doc "Construct a scale of an object to a size (play it with Tween.play, or add it to a TweenAnimation)."
    fun @construct(GGen target, vec3 to, dur duration, int ease) { init(duration, ease); target @=> this.target; "scale" => kind; to => this.to; }

    // Capture the scale at the start
    @doc "(hidden)"
    fun void start() { target.sca() => from; }

    // Scale between the sizes
    @doc "(hidden)"
    fun void apply(float t) { target.sca(from + (to - from) * t); }
}

@doc "A TweenRotate rotates an object to an angle in euler angles, in radians (see Tween.rotate)"
public class TweenRotate extends TweenTrack {

    // Rotation at the start
    @doc "(hidden)"
    vec3 from;

    @doc "The rotation to change to (euler angles in radians)."
    vec3 to;

    @doc "Construct a rotation of an object to an angle (play it with Tween.play, or add it to a TweenAnimation)."
    fun @construct(GGen target, vec3 to, dur duration, int ease) { init(duration, ease); target @=> this.target; "rotate" => kind; to => this.to; }

    // Capture the rotation at the start
    @doc "(hidden)"
    fun void start() { target.rot() => from; }

    // Rotate between the angles
    @doc "(hidden)"
    fun void apply(float t) { target.rot(from + (to - from) * t); }
}

@doc "A TweenRotateBy rotates an object by an angle (relative, see Tween.rotateBy)"
public class TweenRotateBy extends TweenTrack {

    @doc "The angle to rotate by (euler angles in radians)."
    vec3 delta;

    // Progress at the last frame (each frame rotates by the change)
    @doc "(hidden)"
    float last;

    @doc "Construct a rotation of an object by an angle (play it with Tween.play, or add it to a TweenAnimation)."
    fun @construct(GGen target, vec3 delta, dur duration, int ease) { init(duration, ease); target @=> this.target; delta => this.delta; }

    // Start from no rotation
    @doc "(hidden)"
    fun void start() { 0 => last; }

    // Rotate by the change in progress since the last frame
    @doc "(hidden)"
    fun void apply(float t) {
        delta * (t - last) => vec3 step;
        t => last;
        target.rotateX(step.x);
        target.rotateY(step.y);
        target.rotateZ(step.z);
    }
}

// --------------------------------
// Appearance Tweens
// --------------------------------

@doc "TweenMaterial gets and sets the color and alpha of a mesh (only Phong and Flat materials have them)"
public class TweenMaterial {

    @doc "Return true if the mesh has a PhongMaterial."
    fun static int isPhong(GMesh mesh) { return mesh.material().typeOfInstance().isa(PhongMaterial.typeOf()); }

    @doc "Return true if the mesh has a FlatMaterial."
    fun static int isFlat(GMesh mesh) { return mesh.material().typeOfInstance().isa(FlatMaterial.typeOf()); }

    @doc "Return the color of a mesh (or white if its material has no color)."
    fun static vec3 color(GMesh mesh) {
        if (isPhong(mesh)) return (mesh.material() $ PhongMaterial).color();
        if (isFlat(mesh)) return (mesh.material() $ FlatMaterial).color();
        return @(1, 1, 1);
    }

    @doc "Set the color of a mesh (if its material has a color)."
    fun static void color(GMesh mesh, vec3 color) {
        if (isPhong(mesh)) (mesh.material() $ PhongMaterial).color(color);
        else if (isFlat(mesh)) (mesh.material() $ FlatMaterial).color(color);
    }

    @doc "Return the alpha of a mesh (or 1 if its material has no alpha)."
    fun static float alpha(GMesh mesh) {
        if (isPhong(mesh)) return (mesh.material() $ PhongMaterial).alpha();
        if (isFlat(mesh)) return (mesh.material() $ FlatMaterial).alpha();
        return 1;
    }

    @doc "Set the alpha of a mesh (if its material has an alpha)."
    fun static void alpha(GMesh mesh, float alpha) {
        if (isPhong(mesh)) (mesh.material() $ PhongMaterial).alpha(alpha);
        else if (isFlat(mesh)) (mesh.material() $ FlatMaterial).alpha(alpha);
    }
}

@doc "A TweenColor changes the color of a mesh or text (see Tween.color)"
public class TweenColor extends TweenTrack {

    // Mesh to color (or null for a text)
    @doc "(hidden)"
    GMesh @ mesh;

    // Text to color (or null for a mesh)
    @doc "(hidden)"
    GText @ text;

    // Color at the start
    @doc "(hidden)"
    vec3 from;

    @doc "The color to change to."
    vec3 to;

    @doc "Construct a color change of a mesh (play it with Tween.play, or add it to a TweenAnimation)."
    fun @construct(GMesh mesh, vec3 to, dur duration, int ease) { init(duration, ease); mesh @=> this.mesh; mesh @=> target; "color" => kind; to => this.to; }

    @doc "Construct a color change of a text (play it with Tween.play, or add it to a TweenAnimation)."
    fun @construct(GText text, vec3 to, dur duration, int ease) { init(duration, ease); text @=> this.text; text @=> target; "color" => kind; to => this.to; }

    // Capture the color at the start
    @doc "(hidden)"
    fun void start() {
        if (mesh != null) TweenMaterial.color(mesh) => from;
        else { text.color() => vec4 c; @(c.x, c.y, c.z) => from; }
    }

    // Blend between the colors
    @doc "(hidden)"
    fun void apply(float t) {
        from + (to - from) * t => vec3 color;
        if (mesh != null) TweenMaterial.color(mesh, color);
        else text.color(color);
    }
}

@doc "A TweenFade fades the alpha of a mesh or text (meshes are marked transparent, see Tween.fade)"
public class TweenFade extends TweenTrack {

    // Mesh to fade (or null for a text)
    @doc "(hidden)"
    GMesh @ mesh;

    // Text to fade (or null for a mesh)
    @doc "(hidden)"
    GText @ text;

    // Alpha at the start
    @doc "(hidden)"
    float from;

    @doc "The alpha to fade to."
    float to;

    @doc "Construct a fade of a mesh (play it with Tween.play, or add it to a TweenAnimation)."
    fun @construct(GMesh mesh, float to, dur duration, int ease) { init(duration, ease); mesh @=> this.mesh; mesh @=> target; "fade" => kind; to => this.to; }

    @doc "Construct a fade of a text (play it with Tween.play, or add it to a TweenAnimation)."
    fun @construct(GText text, float to, dur duration, int ease) { init(duration, ease); text @=> this.text; text @=> target; "fade" => kind; to => this.to; }

    // Capture the alpha at the start (marking meshes transparent)
    @doc "(hidden)"
    fun void start() {
        if (text != null) { text.alpha() => from; return; }
        mesh.material().transparent(true);
        TweenMaterial.alpha(mesh) => from;
    }

    // Blend between the alphas
    @doc "(hidden)"
    fun void apply(float t) {
        from + (to - from) * t => float alpha;
        if (text != null) text.alpha(alpha);
        else TweenMaterial.alpha(mesh, alpha);
    }
}

// --------------------------------
// Value Tweens
// --------------------------------

@doc "A TweenValue changes a shared float (e.g. a UI slider value that other code reads, see Tween.value)"
public class TweenValue extends TweenTrack {

    @doc "The shared float to change."
    UI_Float @ value;

    // Value at the start
    @doc "(hidden)"
    float from;

    @doc "The value to change to."
    float to;

    @doc "Construct a change of a shared float (play it with Tween.play, or add it to a TweenAnimation)."
    fun @construct(UI_Float value, float to, dur duration, int ease) { init(duration, ease); value @=> this.value; to => this.to; }

    // Capture the value at the start
    @doc "(hidden)"
    fun void start() { value.val() => from; }

    // Blend between the values
    @doc "(hidden)"
    fun void apply(float t) { value.val(from + (to - from) * t); }
}
