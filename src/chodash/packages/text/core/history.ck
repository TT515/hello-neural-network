@doc "TextHistory keeps the undo and redo states of a text field"
public class TextHistory {

    // ----------------------------------
    // Undo State
    // ----------------------------------

    @doc "(hidden)"
    string undoTexts[0];

    @doc "(hidden)"
    int undoCursors[0];

    // ----------------------------------
    // Redo State
    // ----------------------------------

    @doc "(hidden)"
    string redoTexts[0];

    @doc "(hidden)"
    int redoCursors[0];

    // ----------------------------------
    // Active State
    // ----------------------------------

    @doc "(hidden)"
    int wasTyping;

    @doc "The current text of the field"
    string text;

    @doc "The position of the cursor"
    int cursor;

    // ----------------------------------
    // User Input
    // ----------------------------------

    @doc "Step back to the last saved text (false if there is none)"
    fun int undo(string value, int index) { return step(undoTexts, undoCursors, redoTexts, redoCursors, value, index); }

    @doc "Step forward to the last undone text (false if there is none)"
    fun int redo(string value, int index) { return step(redoTexts, redoCursors, undoTexts, undoCursors, value, index); }

    @doc "End a run of typing"
    fun void stopTyping() { false => wasTyping; }
    
    @doc "Clear all text and history"
    fun void clear() {
        undoTexts.clear();
        undoCursors.clear();
        redoTexts.clear();
        redoCursors.clear();
        false => wasTyping;
    }

    // Step the data from the previous state to the next state (undo to redo)
    @doc "(hidden)"
    fun int step(string fromTexts[], int fromCursors[], string toTexts[], int toCursors[], string value, int index) {
        if (fromTexts.size() == 0) return false;
        toTexts << ("" + value);
        toCursors << index;
        fromTexts[fromTexts.size() - 1] => text;
        fromCursors[fromCursors.size() - 1] => cursor;
        fromTexts.popBack();
        fromCursors.popBack();
        false => wasTyping;
        return true;
    }

    @doc "Save text if not typing anymore (storing in undo, clearing redo)"
    fun void save(string value, int index, int isTyping) {
        if (!isTyping || !wasTyping) {
            undoTexts << ("" + value);
            undoCursors << index;
            redoTexts.clear();
            redoCursors.clear();
        }
        isTyping => wasTyping;
    }

}
