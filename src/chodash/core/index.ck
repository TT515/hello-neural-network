@import "utils.ck"
@import "string.ck"
@import "color.ck"
@import "command.ck"
@import "random.ck"
@import "math.ck"

@doc "The core of the program. Manages the scopes shared by different packages."
public class Chodash {

    // ----------------------------------
    // Toolkit Version
    // ----------------------------------

    @doc "(hidden)"
    fun static string version() { return "0.1.0"; }

    // ----------------------------------
    // Scopes (shared by every package)
    // ----------------------------------

    @doc "The list of currently active scopes"
    static string activeScopes[0];

    @doc "Allow commands within a scope to run"
    fun static void enableScope(string scope) { ChodashUtils.addString(activeScopes, scope); }

    @doc "Prevent commands within a scope from running"
    fun static void disableScope(string scope) { ChodashUtils.eraseString(activeScopes, scope); }

    @doc "Check if a scope is currently active"
    fun static int isScopeActive(string scope) { return scope == "" || ChodashUtils.has(activeScopes, scope); }

    @doc "Toggle a scope on or off"
    fun static void toggleScope(string scope){ isScopeActive(scope) ? disableScope(scope) : enableScope(scope); }

    // ----------------------------------
    // Typing (shared by every package)
    // ----------------------------------

    @doc "Whether a text field controls the keyboard"
    static int isTyping;
}
