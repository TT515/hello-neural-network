@import "../../core/command.ck"

@doc "A ClockJob runs a command on a clock's beat grid (every division, or once)"
public class ClockJob {

    @doc "The command of the job."
    Chommand @ command;

    @doc "The grid of the job in beats (e.g. 1 for every beat or 0.25 for sixteenths)."
    float division;

    @doc "Whether the job only runs once (see Clock.quantize)."
    int isOnce;

    // Use Clock.every or Clock.quantize instead
    @doc "(hidden)"
    fun @construct(Chommand command, float division, int isOnce) { command @=> this.command; division => this.division; isOnce => this.isOnce; }

    @doc "The scope of the job (optional, ticks are skipped while the scope is inactive)."
    string scope;

    @doc "Set the scope of the job (and return the job for chaining)."
    fun ClockJob inScope(string scope) { scope => this.scope; return this; }

    // Ticks waiting for the next frame
    @doc "(hidden)"
    int pending;

    @doc "Whether the job is done (cancelled, or a quantized job that has run)."
    int isDone;

    // Shred that counts the ticks in audio time
    @doc "(hidden)"
    Shred @ shred;

    @doc "Stop the job."
    fun void cancel() {
        true => isDone;
        if (shred != null) shred.exit();
    }
}
