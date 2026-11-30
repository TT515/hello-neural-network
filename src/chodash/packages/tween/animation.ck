@import "tween.ck"

@doc "A TweenAnimation plays tweens one after another (and is itself a tween, so play it with Tween.play)"
public class TweenAnimation extends TweenTrack {

    // Steps of the sequence (each step is owned, so only the sequence advances it)
    @doc "(hidden)"
    TweenTrack steps[0];

    // Index of the current step
    @doc "(hidden)"
    int index;

    @doc "Add a tween to the end of the sequence (and return the animation for chaining)."
    fun TweenAnimation add(TweenTrack step) { this @=> step.owner; steps << step; return this; }

    @doc "Add a wait to the end of the sequence (and return the animation for chaining)."
    fun TweenAnimation wait(dur duration) { return add(new TWWait(duration)); }

    @doc "Reset the sequence and all of its steps."
    fun void reset() {
        false => isStarted; false => isDone; false => isCancelled;
        0 => index;
        0 => passes;
        for (TweenTrack step : steps) step.reset();
    }

    @doc "Cancel the current step and the sequence."
    fun void cancel() {
        if (isDone) return;
        if (index < steps.size()) steps[index].cancel();
        true => isCancelled;
        true => isDone;
        done.broadcast();
    }

    @doc "Jump to the end of every remaining step."
    fun void complete() {
        if (isDone) return;
        while (index < steps.size()) { steps[index].complete(); index++; }
        finish();
    }

    // Advance the current step (carrying leftover time into the next step)
    @doc "(hidden)"
    fun float advance(float dt) {
        if (isDone) return dt;
        if (isPaused) return 0;
        true => isStarted;
        while (index < steps.size()) {
            steps[index].advance(dt) => dt;
            if (!steps[index].isDone) return 0;
            index++;
        }

        // Restart or finish once every step is done (animations loop, but never yoyo)
        passes++;
        if (isLooping && steps.size() > 0 && (repeats <= 0 || passes < repeats)) {
            0 => index;
            for (TweenTrack step : steps) step.reset();
            return 0;
        }
        finish();
        return dt;
    }
}
