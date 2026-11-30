@doc "A StackScene is a screen managed by the view controller (e.g. title, gameplay, pause menu)"
public class StackScene {

    @doc "The name of the scene."
    string name;

    @doc "The root object of the scene (connect objects to the root)."
    GGen root;

    @doc "Initialize a scene with a name, which is also its scope (call within an overridden constructor)."
    fun void init(string name) { name => this.name; [name] @=> scopes; }

    @doc "Initialize a scene with a name and the scopes to enable while it runs (call within an overridden constructor)."
    fun void init(string name, string scopes[]) { name => this.name; scopes @=> this.scopes; }

    @doc "The scopes that are enabled while the scene is running (defaults to the scene name)."
    string scopes[0];

    @doc "Whether the scenes below stay visible under this scene."
    int isTransparent;

    @doc "Whether the scenes below keep running under this scene."
    int isPassthrough;

    @doc "Whether the scene is running (managed by the view controller)."
    int isRunning;

    @doc "Whether the scene is visible (managed by the view controller)."
    int isVisible;

    @doc "Construct a scene named Scene."
    fun @construct() { init("Scene"); }

    @doc "Construct a scene with a name, which is also its scope."
    fun @construct(string name) { init(name); }

    @doc "Construct a scene with a name and the scopes to enable while it runs."
    fun @construct(string name, string scopes[]) { init(name, scopes); }

    // OVERRIDE THESE METHODS

    @doc "(OVERRIDE) The function called when the scene is pushed onto the stack"
    fun void enter() {}

    @doc "(OVERRIDE) The function called when the scene leaves the stack"
    fun void exit() {}

    @doc "(OVERRIDE) The function called when a scene above stops this scene from running"
    fun void pause() {}

    @doc "(OVERRIDE) The function called when the scene runs again (once the scenes above leave)"
    fun void resume() {}

    @doc "(OVERRIDE) The function called every frame while the scene is running"
    fun void update() {}
}
