@import "command.ck"

@doc "A KeyboardAxis keeps track of a Chommand and four directions of input"
public class KeyboardAxis {

    // --------------------------------
    // Properties
    // --------------------------------

    @doc "The parent Chommand to send values to."
    Chommand @ command;

    @doc "The (optional) scope of the axis binding."
    "" => string scope;

    // --------------------------------
    //  Direction
    // --------------------------------

    @doc "The current direction of the axis, represented as a 2D vector."
    vec2 direction;

    // --------------------------------
    // Key Codes
    // --------------------------------

    @doc "The key code for the 'up' direction."
    int up; 

    @doc "The key code for the 'down' direction."
    int down; 

    @doc "The key code for the 'left' direction."
    int left; 

    @doc "The key code for the 'right' direction."
    int right;

    // --------------------------------
    // Constructors
    // --------------------------------

    @doc "Construct a KeyboardAxis with a Chommand and four key codes."
    fun @construct(Chommand c, int up, int down, int left, int right) { c @=> command; left => this.left; right => this.right; up => this.up; down => this.down; }

    @doc "Construct a KeyboardAxis with a Chommand, four key codes, and a scope."
    fun @construct(Chommand c, int up, int down, int left, int right, string scope) { this(c, up, down, left, right); scope => this.scope; }

}
