@import "../../core/index.ck"
@import "ease.ck"
@import "tween.ck"
@import "tweens.ck"
@import "animation.ck"

@doc "Tween class to animate objects, colors, and values over time (and to run timers)"
public class Tween {

    // ----------------------------------
    // Tween Playback
    // ----------------------------------

    @doc "The list of playing tweens."
    static TweenTrack tweens[0];

    @doc "The speed of every tween (e.g. 0.5 for slow motion)."
    1 => static float timeScale;

    @doc "Play a tween (built-in tweens are played automatically)."
    fun static TweenTrack play(TweenTrack tween) { if (indexOf(tween) < 0) tweens << tween; return tween; }

    @doc "Remove a tween without cancelling it."
    fun static void remove(TweenTrack tween) {
        indexOf(tween) => int index;
        if (index > -1) tweens.erase(index);
    }

    @doc "Cancel every tween on an object."
    fun static void cancel(GGen target) {
        for (TweenTrack tween : copy()) if (tween.target == target) tween.cancel();
    }

    @doc "Cancel and remove every tween."
    fun static void clear() {
        for (TweenTrack tween : copy()) tween.cancel();
        tweens.clear();
    }

    // ----------------------------------
    // Transform Tweens
    // ----------------------------------

    @doc "Move an object to a position (easing out)."
    fun static TweenTrack move(GGen target, vec3 to, dur duration) { return move(target, to, duration, TweenEase.OUT_QUAD); }

    @doc "Move an object to a position with an easing curve (e.g. TweenEase.LINEAR)."
    fun static TweenTrack move(GGen target, vec3 to, dur duration, int ease) { return play(new TweenMove(target, to, duration, ease)); }

    @doc "Move an object to a 2D position, keeping its depth (easing out)."
    fun static TweenTrack move(GGen target, vec2 to, dur duration) { return move(target, to, duration, TweenEase.OUT_QUAD); }

    @doc "Move an object to a 2D position with an easing curve, keeping its depth."
    fun static TweenTrack move(GGen target, vec2 to, dur duration, int ease) { return move(target, @(to.x, to.y, target.posZ()), duration, ease); }

    @doc "Scale an object to a size (easing out)."
    fun static TweenTrack scale(GGen target, vec3 to, dur duration) { return scale(target, to, duration, TweenEase.OUT_QUAD); }

    @doc "Scale an object to a size with an easing curve."
    fun static TweenTrack scale(GGen target, vec3 to, dur duration, int ease) { return play(new TweenScale(target, to, duration, ease)); }

    @doc "Scale an object to a uniform size (easing out)."
    fun static TweenTrack scale(GGen target, float to, dur duration) { return scale(target, @(to, to, to), duration, TweenEase.OUT_QUAD); }

    @doc "Scale an object to a uniform size with an easing curve."
    fun static TweenTrack scale(GGen target, float to, dur duration, int ease) { return scale(target, @(to, to, to), duration, ease); }

    @doc "Rotate an object to an angle in euler angles, in radians (easing out)."
    fun static TweenTrack rotate(GGen target, vec3 to, dur duration) { return rotate(target, to, duration, TweenEase.OUT_QUAD); }

    @doc "Rotate an object to an angle in euler angles, in radians, with an easing curve."
    fun static TweenTrack rotate(GGen target, vec3 to, dur duration, int ease) { return play(new TweenRotate(target, to, duration, ease)); }

    @doc "Rotate an object by an angle, relative so it works past half a turn and from any orientation (easing out)."
    fun static TweenTrack rotateBy(GGen target, vec3 delta, dur duration) { return rotateBy(target, delta, duration, TweenEase.OUT_QUAD); }

    @doc "Rotate an object by an angle with an easing curve, relative so it works past half a turn and from any orientation."
    fun static TweenTrack rotateBy(GGen target, vec3 delta, dur duration, int ease) { return play(new TweenRotateBy(target, delta, duration, ease)); }

    // ----------------------------------
    // Appearance Tweens
    // ----------------------------------

    @doc "Change the color of a mesh (easing out)."
    fun static TweenTrack color(GMesh mesh, vec3 to, dur duration) { return color(mesh, to, duration, TweenEase.OUT_QUAD); }

    @doc "Change the color of a mesh with an easing curve."
    fun static TweenTrack color(GMesh mesh, vec3 to, dur duration, int ease) { return play(new TweenColor(mesh, to, duration, ease)); }

    @doc "Change the color of a text (easing out)."
    fun static TweenTrack color(GText text, vec3 to, dur duration) { return color(text, to, duration, TweenEase.OUT_QUAD); }

    @doc "Change the color of a text with an easing curve."
    fun static TweenTrack color(GText text, vec3 to, dur duration, int ease) { return play(new TweenColor(text, to, duration, ease)); }

    @doc "Fade the alpha of a mesh (easing out)."
    fun static TweenTrack fade(GMesh mesh, float to, dur duration) { return fade(mesh, to, duration, TweenEase.OUT_QUAD); }

    @doc "Fade the alpha of a mesh with an easing curve."
    fun static TweenTrack fade(GMesh mesh, float to, dur duration, int ease) { return play(new TweenFade(mesh, to, duration, ease)); }

    @doc "Fade the alpha of a text (easing out)."
    fun static TweenTrack fade(GText text, float to, dur duration) { return fade(text, to, duration, TweenEase.OUT_QUAD); }

    @doc "Fade the alpha of a text with an easing curve."
    fun static TweenTrack fade(GText text, float to, dur duration, int ease) { return play(new TweenFade(text, to, duration, ease)); }

    @doc "Change a shared float, e.g. a UI slider value (easing out)."
    fun static TweenTrack value(UI_Float value, float to, dur duration) { return Tween.value(value, to, duration, TweenEase.OUT_QUAD); }

    @doc "Change a shared float with an easing curve."
    fun static TweenTrack value(UI_Float value, float to, dur duration, int ease) { return play(new TweenValue(value, to, duration, ease)); }

    // ----------------------------------
    // Timers
    // ----------------------------------

    @doc "Wait for a duration (e.g. tween.done => now for a pausable sleep)."
    fun static TweenTrack wait(dur duration) { return play(new TWWait(duration)); }

    @doc "Run a command after a duration."
    fun static TweenTrack after(dur duration, Chommand command) { return wait(duration).onDone(command); }

    @doc "Run a command every duration (forever, or a number of times with loop)."
    fun static TweenTrack every(dur duration, Chommand command) { return play(new TWEvery(duration, command)); }

    // ----------------------------------
    // Tween Utils
    // ----------------------------------

    // Return the index of a tween (or -1)
    @doc "(hidden)"
    fun static int indexOf(TweenTrack tween) {
        for (0 => int i; i < tweens.size(); i++) if (tweens[i] == tween) return i;
        return -1;
    }

    // Return a copy of the tweens (so we can modify while iterating)
    @doc "(hidden)"
    fun static TweenTrack[] copy() { TweenTrack _tweens[0]; for (TweenTrack tween : tweens) _tweens << tween; return _tweens; }

    // Cancel running tweens of the same kind on the same object (so tweens never fight)
    @doc "(hidden)"
    fun static void replace(TweenTrack tween) {
        if (tween.target == null || tween.kind == "") return;
        for (TweenTrack other : copy()) {
            if (other == tween || other.owner != null || !other.isStarted || other.isDone) continue;
            if (other.target == tween.target && other.kind == tween.kind) other.cancel();
        }
    }

    // ----------------------------------
    // Tween Updates
    // ----------------------------------

    @doc "Advance every tween by a time step in seconds (e.g. to skip ahead)."
    fun static void step(float dt) {
        for (TweenTrack tween : copy()) {

            // Sequences advance their own steps, and finished tweens are removed
            if (tween.owner != null || tween.isDone) { remove(tween); continue; }

            // Tweens only advance while their scope is active
            if (!Chodash.isScopeActive(tween.scope)) continue;
            if (!tween.isStarted) replace(tween);
            tween.advance(dt);
            if (tween.isDone) remove(tween);
        }
    }

    @doc "(hidden)"
    static time lastUpdate;

    @doc "Update function to call every frame."
    fun static void update() {
        if (now == lastUpdate) return;
        now => lastUpdate;
        step(GG.dt() * timeScale);
    }
}
