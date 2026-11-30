@import "history.ck"

@doc "A TextEditor holds the text, cursor, and selection of a field, and edits them"
public class TextEditor {

    // ----------------------------------
    // Text State
    // ----------------------------------

    @doc "The text of the field"
    string text;

    @doc "The position of the cursor"
    int cursor;

    @doc "The end of the selection (or the cursor when no selection)"
    int anchor;

    @doc "The undo and redo steps"
    TextHistory history;

    // ----------------------------------
    // Options
    // ----------------------------------

    @doc "Most characters allowed (0 for no limit)"
    int maxLength;

    @doc "Whether the text is hidden (words then span the whole text)"
    int isMasked;

    // ----------------------------------
    // Setting Text
    // ----------------------------------

    @doc "Replace the text, moving the cursor to the end and clearing the history"
    fun void set(string value) {
        limit(clean(value)) => text;
        text.length() => cursor => anchor;
        history.clear();
    }

    @doc "Format text to convert line breaks and tabs into spaces"
    fun string clean(string value) {
        "" => string result;
        for (0 => int i; i < value.length(); i++) {
            value.charAt(i) => int character;
            if (character == '\n' || character == '\r' || character == '\t') " " +=> result;
            else if (character >= ' ' && character <= '~') value.substring(i, 1) +=> result;
        }
        return result;
    }

    @doc "Cut text down to the character limit"
    fun string limit(string value) {
        if (maxLength == 0 || value.length() <= maxLength) return value;
        return value.substring(0, maxLength);
    }

    // ----------------------------------
    // Selection
    // ----------------------------------

    @doc "Return the start of the selection"
    fun int selectionStart() { return Math.min(cursor, anchor) $ int; }

    @doc "Return the end of the selection"
    fun int selectionEnd() { return Math.max(cursor, anchor) $ int; }

    @doc "Return the selected text"
    fun string selection() { return getTextBetween(selectionStart(), selectionEnd()); }

    @doc "Select between two positions (the cursor goes to the second)"
    fun void select(int from, int to) {
        clamp(from) => anchor;
        clamp(to) => cursor;
        history.stopTyping();
    }

    @doc "Move the cursor to a position, selecting from the anchor with Shift"
    fun void moveTo(int index, int shift) { select(shift ? anchor : index, index); }

    @doc "Keep a position inside the text"
    fun int clamp(int index) { return Math.clampi(index, 0, text.length()); }

    @doc "Return the text between two positions"
    fun string getTextBetween(int from, int to) {
        if (to <= from) return "";
        return text.substring(from, to - from);
    }

    // ----------------------------------
    // Editing
    // ----------------------------------

    @doc "Replace the selection with text, within the character limit (true if the text changed)"
    fun int replace(string value, int isTyping) {
        selectionStart() => int start;
        selectionEnd() => int end;

        // Limit the text to the maximum length
        if (maxLength > 0) {
            maxLength - (text.length() - (end - start)) => int padding;
            if (padding <= 0) "" => value;
            else if (value.length() > padding) value.substring(0, padding) => value;
        }
        if (value == "" && start == end) return false;

        // Save the current text and cursor for undo
        history.save(text, cursor, isTyping);
        getTextBetween(0, start) + value + getTextBetween(end, text.length()) => text;
        start + value.length() => cursor => anchor;
        return true;
    }

    @doc "Erase the selection, or a character or word before (-1) or after (1) the cursor (true if the text changed)"
    fun int erase(int direction, int byWord) {
        if (cursor == anchor) {
            if (byWord) (direction < 0 ? wordStart(cursor) : wordEnd(cursor)) => anchor;
            else clamp(cursor + direction) => anchor;
        }
        return replace("", false);
    }

    @doc "Undo the last edit (true if the text changed)"
    fun int undo() {
        if (!history.undo(text, cursor)) return false;
        history.text => text;
        history.cursor => cursor => anchor;
        return true;
    }

    @doc "Redo the last undone edit (true if the text changed)"
    fun int redo() {
        if (!history.redo(text, cursor)) return false;
        history.text => text;
        history.cursor => cursor => anchor;
        return true;
    }

    // ----------------------------------
    // Moving
    // ----------------------------------

    @doc "Move the cursor left (-1) or right (1) by a character or word, selecting with Shift"
    fun void move(int direction, int shift, int byWord) {
        if (byWord) moveTo(direction < 0 ? wordStart(cursor) : wordEnd(cursor), shift);
        else if (!shift && cursor != anchor) moveTo(direction < 0 ? selectionStart() : selectionEnd(), false);
        else moveTo(clamp(cursor + direction), shift);
    }

    @doc "Move the cursor to the start (-1) or end (1), selecting with Shift"
    fun void moveToEnd(int direction, int shift) { moveTo(direction < 0 ? 0 : text.length(), shift); }

    // ----------------------------------
    // Words
    // ----------------------------------

    @doc "Return true if a character is part of a word (letters, digits, and underscores)"
    fun int isWordCharacter(int character) {
        return (character >= 'a' && character <= 'z') || (character >= 'A' && character <= 'Z') || (character >= '0' && character <= '9') || character == '_';
    }

    @doc "Return the start of the word before a position"
    fun int wordStart(int index) {
        if (isMasked) return 0;
        index => int i;
        while (i > 0 && !isWordCharacter(text.charAt(i - 1))) i--;
        while (i > 0 && isWordCharacter(text.charAt(i - 1))) i--;
        return i;
    }

    @doc "Return the end of the word after a position"
    fun int wordEnd(int index) {
        if (isMasked) return text.length();
        index => int i;
        while (i < text.length() && !isWordCharacter(text.charAt(i))) i++;
        while (i < text.length() && isWordCharacter(text.charAt(i))) i++;
        return i;
    }

    @doc "Select the word at a position"
    fun void selectWord(int index) {
        if (isMasked) { select(0, text.length()); return; }
        clamp(index) => int start;
        start => int end;
        while (start > 0 && isWordCharacter(text.charAt(start - 1))) start--;
        while (end < text.length() && isWordCharacter(text.charAt(end))) end++;
        select(start, end);
    }
}
