@import "../../core/index.ck"
@import "rig.ck"

@doc "The Camera class updates an array of CameraRigs every frame."
public class Camera {

    // ----------------------------------
    // Camera Updates
    // ----------------------------------

    @doc "(hidden)"
    static time lastUpdate;

    @doc "Update function to call every frame (after physics updates)."
    fun static void update() {
        if (now == lastUpdate) return;
        now => lastUpdate;
        GG.dt() => float dt;
        for (CameraRig rig : CameraRig.rigs) rig.update(dt);
    }

    @doc "Remove a camera rig."
    fun static void remove(CameraRig rig) {
        for (0 => int i; i < CameraRig.rigs.size(); i++) if (CameraRig.rigs[i] == rig) { CameraRig.rigs.erase(i); break; }
    }

    @doc "Clear all cameras."
    fun static void clear() { CameraRig.rigs.clear(); }
}
