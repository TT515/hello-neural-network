@import "../../core/command.ck"
@import "ease.ck"

@doc "A TweenTrack animates something over time (override start and apply for custom tweens)"
public class TweenTrack {

    @doc "The length of the tween."
    dur duration;

    @doc "The easing curve of the tween (e.g. TweenEase.OUT_QUAD)."
    TweenEase.OUT_QUAD => int ease;

    @doc "Initialize a tween with a length and easing curve (call within an overridden constructor)."
    fun void init(dur duration, int ease) { duration => this.duration; ease => this.ease; }

    @doc "The object of the tween (optional, so Tween.cancel can find it)."
    GGen @ target;

    @doc "The kind of the tween (optional, a new tween replaces a running one of the same kind on the same object)."
    string kind;

    @doc "The scope of the tween (optional, the tween only advances while the scope is active)."
    string scope;

    @doc "Set the scope of the tween (and return the tween for chaining)."
    fun TweenTrack inScope(string scope) { scope => this.scope; return this; }

    // Command to run when the tween completes (set it through onDone)
    @doc "(hidden)"
    Chommand @ command;

    @doc "Run a command when the tween completes (and return the tween for chaining)."
    fun TweenTrack onDone(Chommand command) { command @=> this.command; return this; }

    // Whether the tween repeats (set it through loop)
    @doc "(hidden)"
    int isLooping;

    // Number of times to play in total (0 repeats forever)
    @doc "(hidden)"
    int repeats;

    // Whether every repeat plays there and back (set it through yoyo)
    @doc "(hidden)"
    int isYoyo;

    @doc "Repeat the tween forever (and return the tween for chaining)."
    fun TweenTrack loop() { true => isLooping; 0 => repeats; return this; }

    @doc "Play the tween a number of times in total (and return the tween for chaining)."
    fun TweenTrack loop(int times) { true => isLooping; times => repeats; return this; }

    @doc "Play the tween there and back on every repeat (and return the tween for chaining)."
    fun TweenTrack yoyo() { true => isYoyo; return this; }

    @doc "Whether the tween has started."
    int isStarted;

    @doc "Whether the tween is paused."
    int isPaused;

    @doc "Whether the tween has completed or been cancelled."
    int isDone;

    @doc "Whether the tween was cancelled."
    int isCancelled;

    // Whether the current pass plays backward (on yoyo laps)
    @doc "(hidden)"
    int isReversed;

    // Seconds into the current pass
    @doc "(hidden)"
    float elapsed;

    // Number of passes played
    @doc "(hidden)"
    int passes;

    @doc "The event broadcast when the tween completes or is cancelled (e.g. tween.done => now)."
    Event done;

    // Sequence that owns the tween (owned tweens are advanced by their sequence)
    @doc "(hidden)"
    TweenTrack @ owner;

    // ----------------------------------------
    // Playback Functions
    // ----------------------------------------

    @doc "Pause the tween."
    fun void pause() { true => isPaused; }

    @doc "Resume the tween."
    fun void resume() { false => isPaused; }

    @doc "Stop the tween where it is (without running its command)."
    fun void cancel() {
        if (isDone) return;
        true => isCancelled;
        true => isDone;
        done.broadcast();
    }

    @doc "Jump to the end of the tween and finish it."
    fun void complete() {
        if (isDone) return;
        if (!isStarted) { true => isStarted; start(); }
        set(1);
        finish();
    }

    @doc "Reset the tween so it can be played again."
    fun void reset() {
        false => isStarted; false => isDone; false => isCancelled; false => isReversed;
        0 => elapsed;
        0 => passes;
    }

    // Return true once every pass has played (yoyos take two passes per repeat)
    @doc "(hidden)"
    fun int isFinalPass() {
        if (isLooping && repeats <= 0) return false;
        (isLooping ? repeats : 1) * (isYoyo ? 2 : 1) => int total;
        return passes >= total;
    }

    // Advance the tween and return the leftover time (in seconds) once it completes
    @doc "(hidden)"
    fun float advance(float dt) {
        if (isDone) return dt;
        if (isPaused) return 0;
        if (!isStarted) { true => isStarted; start(); }

        // Tweens without a duration finish immediately (or lap every frame)
        duration / second => float total;
        if (total <= 0) {
            set(1);
            if (isLooping) { lap(); return 0; }
            finish();
            return dt;
        }

        // Finish or start the next pass once the tween reaches the end
        dt +=> elapsed;
        while (elapsed >= total) {
            set(1);
            passes++;
            lap();
            if (isFinalPass()) {
                elapsed - total => float leftover;
                total => elapsed;
                finish();
                return leftover;
            }
            total -=> elapsed;
            if (isYoyo) !isReversed => isReversed;
        }
        set(elapsed / total);
        return 0;
    }

    // Apply the eased progress (reversed on yoyo laps)
    @doc "(hidden)"
    fun void set(float t) { apply(TweenEase.apply(ease, isReversed ? 1 - t : t)); }

    // Finish the tween, run its command, and broadcast the event
    @doc "(hidden)"
    fun void finish() {
        true => isDone;
        if (command != null) command.run();
        done.broadcast();
    }

    // OVERRIDE THESE METHODS

    @doc "(OVERRIDE) The function called when the tween starts (e.g. to capture where it starts from)"
    fun void start() {}

    @doc "(OVERRIDE) The function called every frame with the eased progress (0 to 1, overshooting for back and elastic curves)"
    fun void apply(float progress) {}

    @doc "(OVERRIDE) The function called every time the tween finishes a pass (every lap of a loop)"
    fun void lap() {}
}

@doc "A TWWait waits for a duration (e.g. delays and timers, see Tween.wait)"
public class TWWait extends TweenTrack {

    @doc "Construct a wait for a duration."
    fun @construct(dur duration) { init(duration, TweenEase.LINEAR); }
}

@doc "A TWEvery runs a command every lap (forever, or a number of times with loop, see Tween.every)"
public class TWEvery extends TweenTrack {

    @doc "The command to run every lap."
    Chommand @ action;

    @doc "Construct a timer that runs a command every duration."
    fun @construct(dur duration, Chommand action) { init(duration, TweenEase.LINEAR); action @=> this.action; true => isLooping; }

    @doc "Run the command."
    fun void lap() { action.run(); }
}
