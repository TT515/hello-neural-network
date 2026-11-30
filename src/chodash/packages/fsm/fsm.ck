//-----------------------------------------------------------------------------
// name: fsm.ck
// desc: a basic finite state machine (FSM)
//
//   FSMState -- extendable base class for a state
//   FSM      -- manages a set of states and transitions
//
// usage:
//
//   @import "fsm.ck"
//
//   class Idle extends FSMState {
//       fun void enter(FSMState@ from) { <<< "entered", name >>>; }
//       fun void update(float dt) { if (elapsed > 2) transition("run"); }
//   }
//   class Run extends FSMState { ... }
//
//   FSM fsm;
//   fsm.add("idle", new Idle);
//   fsm.add("run", new Run);
//   fsm.start("idle");
//
//   while (true) {
//       GG.nextFrame() => now;
//       FSM.update();
//   }
//-----------------------------------------------------------------------------

@doc "An FSMState is one state of an FSM (extend this and override any of enter / update / exit)"
public class FSMState
{
    @doc "Name this state was registered under (set by FSM.add())"
    string name;
    @doc "The machine that owns this state (set by FSM.add())"
    FSM@ fsm;
    @doc "Seconds spent in this state since it was last entered"
    float elapsed;

    @doc "(OVERRIDE) Called when the machine transitions into this state, after calling exit on the previous state (if any)"
    fun void enter(FSMState@ from) {}
    @doc "(OVERRIDE) Called on every FSM update while this state is active"
    fun void update(float dt) {}
    @doc "(OVERRIDE) Called when the machine transitions out of this state, before calling enter on the new state"
    fun void exit(FSMState@ to) {}

    @doc "Request a transition on the owning machine"
    fun void transition(string to)
    {
        if (fsm == null) {
            cherr <= "[FSMState] '" <= name <= "' is not part of an FSM" <= IO.newline();
            return;
        }
        fsm.transition(to);
    }
}

@doc "An FSM owns and manages a set of named states (call FSM.update() every frame)"
public class FSM
{
    // dictionary of states
    @doc "(hidden)"
    FSMState@ _states[0];
    @doc "(hidden)"
    FSMState@ _current;
    @doc "(hidden)"
    FSMState@ _previous;

    // transitions requested from inside enter()/exit() are deferred
    @doc "(hidden)"
    int _transitioning;
    @doc "(hidden)"
    string _pending;
    @doc "(hidden)"
    int _has_pending;

    // every machine, so FSM.update() can update them each frame
    @doc "(hidden)"
    static FSM@ _machines[0];
    @doc "(hidden)"
    static time _last_update;

    @doc "Whether FSM.update() updates this machine (false to call update(dt) yourself)"
    true => int autoUpdate;

    @doc "Construct a machine (updated by FSM.update())"
    fun @construct() { _machines << this; }

    @doc "Register a state"
    fun FSMState add(string name, FSMState s)
    {
        if (_states.isInMap(name)) {
            cherr <= "[FSM] replacing existing state '" <= name <= "'" <= IO.newline();
        }
        name => s.name;
        this @=> s.fsm;
        s @=> _states[name];
        return s;
    }

    @doc "Enter the initial state"
    fun void start(string name)
    {
        transition(name);
    }

    @doc "Transition to a new state, calling exit() on the previous state and enter() on the new one (transitioning to the current state re-enters it)"
    fun void transition(string to)
    {
        if (!_states.isInMap(to)) {
            cherr <= "[FSM] no state named '" <= to <= "'" <= IO.newline();
            return;
        }

        // if called from within enter()/exit(), queue it
        if (_transitioning) {
            to => _pending;
            true => _has_pending;
            return;
        }

        true => _transitioning;
        to => string next;
        while (true) {
            if (_current != null) _current.exit(_states[next]);
            _current @=> _previous;
            _states[next] @=> _current;
            0 => _current.elapsed;
            _current.enter(_previous);

            if (!_has_pending) break;
            _pending => next;
            false => _has_pending;
        }
        false => _transitioning;
    }

    @doc "Update every machine with autoUpdate on (call once per frame)"
    fun static void update()
    {
        if (now == _last_update) return;
        now => _last_update;
        for (FSM machine : _machines) if (machine.autoUpdate) machine.update(GG.dt());
    }

    @doc "Forget a machine (FSM.update() stops updating it)"
    fun static void remove(FSM machine)
    {
        for (0 => int i; i < _machines.size(); i++) {
            if (_machines[i] == machine) {
                _machines.erase(i);
                return;
            }
        }
    }

    @doc "Forget every machine"
    fun static void clear()
    {
        _machines.clear();
    }

    @doc "Update the active state by a time step in seconds"
    fun void update(float dt)
    {
        if (_current == null) return;
        dt +=> _current.elapsed;
        _current.update(dt);
    }

    // queries ----------------------------------------------------------------

    @doc "Return the current state (or null)"
    fun FSMState current() { return _current; }
    @doc "Return the previous state (or null)"
    fun FSMState previous() { return _previous; }
    @doc "Return a state by name (or null)"
    fun FSMState get(string name)
    {
        if (_states.isInMap(name)) return _states[name];
        return null;
    }
    @doc "Return true if a state is registered under a name"
    fun int has(string name) { return _states.isInMap(name); }

    @doc "Return the name of the current state (or an empty string)"
    fun string currentName() { return _current == null ? "" : _current.name; }
    @doc "Return the name of the previous state (or an empty string)"
    fun string previousName() { return _previous == null ? "" : _previous.name; }
    @doc "Return true if the machine is in a state"
    fun int inState(string name) { return _current != null && _current.name == name; }
}
