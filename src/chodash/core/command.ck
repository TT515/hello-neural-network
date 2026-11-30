@doc "A Chommand (ChucK command) is an overridable class that defines a callback function."
public class Chommand {

    // ---------------------------------------------
    // Metadata
    // ---------------------------------------------

    @doc "The name of the command"
    string name;

    @doc "The description of the command"
    string description;

    // ---------------------------------------------
    // Initialization
    // ---------------------------------------------

    @doc "Initialize a Chommand with a name (call within overriden constructor)."
    fun void init(string name) { name => this.name; }

    @doc "Initialize a Chommand with a name and description (call within overriden constructor)."
    fun void init(string name, string description){ name => this.name; description => this.description; }

    fun @construct() { init("Name", "Description"); }

    @doc "(hidden)"
    fun @construct(string name) { init(name); }

    @doc "(hidden)"
    fun @construct(string name, string description){ init(name, description); }


    // ---------------------------------------------
    // Timing
    // ---------------------------------------------

    @doc "The time that the command key was pressed."
    time pressTime;

    @doc "The time that the command key was held down."
    time holdTime;

    @doc "Return the duration of time since the command was pressed."
    fun dur elapsed() { return now - pressTime; }

    @doc "An integer to keep track of multiple bindings for one command. (e.g. Up and W should coexist for the 'move up' command)"
    int holds;

    // ---------------------------------------------
    // Override
    // ---------------------------------------------

    @doc "(OVERRIDE) The function called when the command is run"
    fun void run() {}

    @doc "(OVERRIDE) The function called when the command is held"
    fun void hold(dur elapsed) {}

    @doc "(OVERRIDE) The function called when the command is released"
    fun void release(dur elapsed) {}

    @doc "(OVERRIDE) The function called when a direction is intended"
    fun void move(vec2 direction) {}
}
