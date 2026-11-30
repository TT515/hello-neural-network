@import "../../core/index.ck"
@import "job.ck"

@doc "A Clock keeps musical time (sample-accurate events for sound, positions and commands for visuals)"
public class Clock {

    // Every clock (so Clock.update can run their commands on the frame)
    @doc "(hidden)"
    static Clock @ clocks[0];

    // Tempo in beats per minute
    @doc "(hidden)"
    120 => float tempo;

    @doc "The number of beats in a bar."
    4 => int beatsPerBar;

    // Swing of the offbeat eighths (set it through swing)
    @doc "(hidden)"
    0.5 => float swingAmount;

    @doc "The event broadcast on every beat in audio time (e.g. clock.beat => now in a sound shred)."
    Event beat;

    @doc "The event broadcast on every bar in audio time (e.g. clock.bar => now in a sound shred)."
    Event bar;

    // Position when the clock last started, stopped, or changed tempo (in beats)
    @doc "(hidden)"
    float originBeats;

    // Time of the origin (beats are counted from here while running)
    @doc "(hidden)"
    time origin;

    @doc "Whether the clock is running."
    int isRunning;

    // Generation of the shreds (bumped on every restart so old shreds stop)
    @doc "(hidden)"
    int epoch;

    @doc "The jobs of the clock (commands on its beat grid)."
    ClockJob @ jobs[0];

    // Shred that broadcasts the beat and bar events
    @doc "(hidden)"
    Shred @ ticker;

    @doc "Construct a clock at 120 beats per minute (stopped until start)."
    fun @construct() { this(120); }

    @doc "Construct a clock at a tempo in beats per minute (stopped until start)."
    fun @construct(float bpm) { bpm => tempo; now => origin; clocks << this; }

    // ----------------------------------
    // Settings
    // ----------------------------------

    @doc "Return the tempo (in beats per minute)."
    fun float bpm() { return tempo; }

    @doc "Set the tempo in beats per minute (keeping the current position)."
    fun void bpm(float value) {
        position() => originBeats;
        now => origin;
        Math.max(1, value) => tempo;
        restart();
    }

    @doc "Set the number of beats in a bar."
    fun void meter(int beats) { Math.max(1, beats) $ int => beatsPerBar; }

    @doc "Set the number of beats in a bar (the note value is only for reference, e.g. meter(6, 8))."
    fun void meter(int beats, int unit) { meter(beats); }

    @doc "Set the swing (0.5 is straight, about 0.66 is a triplet feel; offbeat eighths land later)."
    fun void swing(float amount) { Math.clampf(amount, 0.5, 0.9) => swingAmount; restart(); }

    // ----------------------------------
    // Transport
    // ----------------------------------

    @doc "Start the clock (from where it stopped)."
    fun void start() {
        if (isRunning) return;
        now => origin;
        true => isRunning;
        restart();
    }

    @doc "Stop the clock (keeping the position)."
    fun void stop() {
        if (!isRunning) return;
        position() => originBeats;
        false => isRunning;
        restart();
    }

    @doc "Reset the clock to beat 0 (keeping it running or stopped)."
    fun void reset() {
        0 => originBeats;
        now => origin;
        restart();
    }

    // ----------------------------------
    // Position
    // ----------------------------------

    @doc "Return the length of a beat."
    fun dur beatDur() { return (60.0 / tempo)::second; }

    @doc "Return the length of a number of beats (e.g. Tween.fade(x, 1, clock.beats(2)))."
    fun dur beats(float count) { return count * beatDur(); }

    @doc "Return the number of beats since the start (frozen while stopped)."
    fun float position() {
        if (!isRunning) return originBeats;
        return originBeats + (now - origin) / beatDur();
    }

    @doc "Return the current beat (counting from 0)."
    fun int beatIndex() { return Math.floor(position()) $ int; }

    @doc "Return the current bar (counting from 0)."
    fun int barIndex() { return Math.floor(position() / beatsPerBar) $ int; }

    @doc "Return how far through the beat the clock is (0 to 1, e.g. to pulse a light)."
    fun float phase() { position() => float p; return p - Math.floor(p); }

    @doc "Return how far through the bar the clock is (0 to 1)."
    fun float barPhase() { position() / beatsPerBar => float p; return p - Math.floor(p); }

    @doc "Return the time until the next point on the grid (e.g. clock.next(0.5) => now for the next eighth)."
    fun dur next(float division) { return (gridAfter(position(), division) - position()) * beatDur(); }

    // Return the next grid point strictly after a position (in beats, with swing applied)
    @doc "(hidden)"
    fun float gridAfter(float p, float division) {
        Math.max(division, 0.001) => float d;
        Math.floor(p / d) $ int => int k;
        while (warp(k * d) <= p + 0.000001) k++;
        return warp(k * d);
    }

    // Move offbeat eighths later by the swing (0.5 leaves the grid straight)
    @doc "(hidden)"
    fun float warp(float b) {
        Math.floor(b) => float whole;
        b - whole => float f;
        if (f < 0.5) return whole + f * 2 * swingAmount;
        return whole + swingAmount + (f - 0.5) * 2 * (1 - swingAmount);
    }

    // ----------------------------------
    // Jobs
    // ----------------------------------

    @doc "Run a command every division of a beat (e.g. 1 for beats, 0.25 for sixteenths, 4 for bars of 4/4)."
    fun ClockJob every(float division, Chommand command) { return add(new ClockJob(command, division, false)); }

    @doc "Run a command once on the next point of the grid (e.g. a key press that lands on the beat)."
    fun ClockJob quantize(Chommand command, float division) { return add(new ClockJob(command, division, true)); }

    // Add a job (and start counting its ticks if the clock is running)
    @doc "(hidden)"
    fun ClockJob add(ClockJob job) {
        jobs << job;
        if (isRunning) spork ~ count(job, epoch) @=> job.shred;
        return job;
    }

    @doc "Cancel every job of the clock."
    fun void clear() {
        for (ClockJob job : jobs) job.cancel();
        jobs.clear();
    }

    // ----------------------------------
    // Clock Shreds (audio time)
    // ----------------------------------

    // Restart the shreds (whenever the tempo, swing, or transport changes)
    @doc "(hidden)"
    fun void restart() {
        epoch++;
        if (ticker != null) ticker.exit();
        null @=> ticker;
        for (ClockJob job : jobs) if (job.shred != null) { job.shred.exit(); null @=> job.shred; }
        if (!isRunning) return;
        spork ~ tick(epoch) @=> ticker;
        for (ClockJob job : jobs) if (!job.isDone) spork ~ count(job, epoch) @=> job.shred;
    }

    // Broadcast the beat and bar events
    @doc "(hidden)"
    fun void tick(int current) {
        while (isRunning && current == epoch) {
            next(1) => now;
            if (!isRunning || current != epoch) return;
            beat.broadcast();
            if (((Math.round(position()) $ int) % beatsPerBar) == 0) bar.broadcast();
        }
    }

    // Count the ticks of a job (they run on the next frame in Clock.update)
    @doc "(hidden)"
    fun void count(ClockJob job, int current) {
        while (!job.isDone && isRunning && current == epoch) {
            next(job.division) => now;
            if (job.isDone || !isRunning || current != epoch) return;
            job.pending++;
            if (job.isOnce) return;
        }
    }

    // ----------------------------------
    // Clock Updates (frame time)
    // ----------------------------------

    @doc "(hidden)"
    static time lastUpdate;

    @doc "Update function to call every frame (runs the commands of every clock whose ticks arrived since the last frame)."
    fun static void update() {
        if (now == lastUpdate) return;
        now => lastUpdate;
        for (Clock clock : clocks) clock.dispatch();
    }

    // Run the pending ticks of each job (dropping ticks while the job's scope is inactive)
    @doc "(hidden)"
    fun void dispatch() {
        ClockJob _jobs[0];
        for (ClockJob job : jobs) _jobs << job;
        for (ClockJob job : _jobs) {
            if (job.pending == 0) continue;
            job.pending => int ticks;
            0 => job.pending;
            if (Chodash.isScopeActive(job.scope)) repeat (job.isOnce ? 1 : ticks) job.command.run();
            if (job.isOnce) { true => job.isDone; removeJob(job); }
        }
        for (0 => int i; i < jobs.size(); i++) if (jobs[i].isDone) { jobs.erase(i); i--; }
    }

    // Remove a job from the clock
    @doc "(hidden)"
    fun void removeJob(ClockJob job) {
        for (0 => int i; i < jobs.size(); i++) if (jobs[i] == job) { jobs.erase(i); break; }
    }

    @doc "Stop and forget a clock (cancelling its jobs)."
    fun static void remove(Clock clock) {
        clock.stop();
        clock.clear();
        for (0 => int i; i < clocks.size(); i++) if (clocks[i] == clock) { clocks.erase(i); break; }
    }

    @doc "Stop and forget every clock (e.g. when re-running a file while live coding)."
    fun static void clearAll() {
        for (Clock clock : clocks) { clock.stop(); clock.clear(); }
        clocks.clear();
    }
}
