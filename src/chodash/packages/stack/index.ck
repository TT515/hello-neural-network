@import "../../core/index.ck"
@import "./scene.ck"
@import "./elements.ck"

@doc "Stack class to navigate between scenes (a view controller where the top scene runs, and transparent or passthrough scenes let the ones below show or run)"
public class Stack {

    // ----------------------------------
    // Scene Stack
    // ----------------------------------

    @doc "The list of scenes (the last scene is on top)."
    static StackScene stack[0];

    @doc "Return the number of scenes in the stack."
    fun static int size() { return stack.size(); }

    @doc "Return the top scene (or null if the stack is empty)."
    fun static StackScene @ top() { if (stack.size() == 0) return null; return stack[stack.size() - 1]; }

    @doc "Return true if the scene is in the stack."
    fun static int has(StackScene scene) {
        for (StackScene other : stack) if (other == scene) return true;
        return false;
    }

    // ----------------------------------
    // Scene Navigation
    // ----------------------------------

    @doc "Push a scene on top of the stack and enter it."
    fun static void push(StackScene scene) {
        if (has(scene)) return;
        stack << scene;
        true => scene.isRunning;
        refresh();
        scene.enter();
    }

    @doc "Pop the top scene off the stack and exit it (returning the scene, or null if the stack is empty)."
    fun static StackScene @ pop() {
        top() @=> StackScene scene;
        if (scene == null) return null;
        close(scene);
        refresh();
        return scene;
    }

    @doc "Pop scenes until the scene is on top."
    fun static void popTo(StackScene scene) {
        if (!has(scene)) return;
        while (top() != scene) close(top());
        refresh();
    }

    @doc "Replace the top scene with a new scene."
    fun static void replace(StackScene scene) {
        if (has(scene)) return;
        if (top() != null) close(top());
        push(scene);
    }

    @doc "Remove a scene from anywhere in the stack."
    fun static void remove(StackScene scene) {
        if (!has(scene)) return;
        close(scene);
        refresh();
    }

    @doc "Exit every scene in the stack."
    fun static void clear() {
        while (stack.size() > 0) close(top());
    }

    // ----------------------------------
    // Scene Bookkeeping
    // ----------------------------------

    // Hide the scene, disable its scopes, and exit it (without refreshing the stack)
    @doc "(hidden)"
    fun static void close(StackScene scene) {
        for (0 => int i; i < stack.size(); i++) {
            if (stack[i] == scene) { stack.erase(i); break; }
        }
        if (scene.isVisible) { false => scene.isVisible; scene.root --< GG.scene(); }
        for (string scope : scene.scopes) Chodash.disableScope(scope);
        false => scene.isRunning;
        scene.exit();
    }

    // Recompute which scenes are running and visible (from the top down)
    @doc "(hidden)"
    fun static void refresh() {
        true => int isRunning;
        true => int isVisible;
        for (stack.size() - 1 => int i; i >= 0; i--) {
            stack[i] @=> StackScene scene;

            // Pause or resume the scene
            if (scene.isRunning && !isRunning) { false => scene.isRunning; scene.pause(); }
            else if (!scene.isRunning && isRunning) { true => scene.isRunning; scene.resume(); }

            // Show or hide the scene
            if (scene.isVisible != isVisible) {
                isVisible => scene.isVisible;
                if (isVisible) scene.root --> GG.scene();
                else scene.root --< GG.scene();
            }

            // Continue down the stack only through passthrough and transparent scenes
            isRunning && scene.isPassthrough => isRunning;
            isVisible && scene.isTransparent => isVisible;
        }

        // Disable the scopes of paused scenes, then enable the scopes of running scenes
        for (StackScene scene : stack) if (!scene.isRunning) for (string scope : scene.scopes) Chodash.disableScope(scope);
        for (StackScene scene : stack) if (scene.isRunning) for (string scope : scene.scopes) Chodash.enableScope(scope);
    }

    // ----------------------------------
    // Scene Updates
    // ----------------------------------

    @doc "(hidden)"
    static time lastUpdate;

    @doc "Update function to call every frame (updates every running scene, from the bottom up)."
    fun static void update() {
        if (now == lastUpdate) return;
        now => lastUpdate;
        StackScene _stack[0];
        for (0 => int i; i < stack.size(); i++) _stack << stack[i];
        for (StackScene scene : _stack) if (scene.isRunning) scene.update();
    }
}

// --------------------------------
// Navigation Commands
// --------------------------------

@doc "A StackPushCommand pushes a scene when the command runs"
public class StackPushCommand extends Chommand {

    @doc "The scene to push."
    StackScene @ scene;

    @doc "Construct a command that pushes a scene."
    fun @construct(StackScene scene){ init("Push " + scene.name); scene @=> this.scene; }

    @doc "Push the scene."
    fun void run() { Stack.push(scene); }
}

@doc "A StackPopCommand pops the top scene when the command runs"
public class StackPopCommand extends Chommand {

    @doc "Construct a command that pops the top scene."
    fun @construct(){ init("Pop"); }

    @doc "Pop the top scene."
    fun void run() { Stack.pop(); }
}

@doc "A StackPopToCommand pops back to a scene when the command runs"
public class StackPopToCommand extends Chommand {

    @doc "The scene to pop back to."
    StackScene @ scene;

    @doc "Construct a command that pops back to a scene."
    fun @construct(StackScene scene){ init("Pop To " + scene.name); scene @=> this.scene; }

    @doc "Pop scenes until the scene is on top."
    fun void run() { Stack.popTo(scene); }
}

@doc "A StackReplaceCommand replaces the top scene when the command runs"
public class StackReplaceCommand extends Chommand {

    @doc "The scene to replace the top scene with."
    StackScene @ scene;

    @doc "Construct a command that replaces the top scene."
    fun @construct(StackScene scene){ init("Replace " + scene.name); scene @=> this.scene; }

    @doc "Replace the top scene with the scene."
    fun void run() { Stack.replace(scene); }
}
