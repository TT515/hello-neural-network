@doc "Chostring holds string helpers (splitting, padding, wrapping, and file paths)"
public class Chostring {

    // --------------------------------
    // Pieces
    // --------------------------------

    @doc "Return the pieces of text between a separator (each character if the separator is empty)"
    fun static string[] split(string text, string separator) {
        string pieces[0];
        if (separator == "") {
            for (0 => int i; i < text.length(); i++) pieces << text.substring(i, 1);
            return pieces;
        }
        0 => int start;
        text.find(separator) => int index;
        while (index >= 0) {
            pieces << text.substring(start, index - start);
            index + separator.length() => start;
            text.find(separator, start) => index;
        }
        pieces << text.substring(start);
        return pieces;
    }

    @doc "Return pieces of text joined by a separator"
    fun static string join(string pieces[], string separator) {
        "" => string text;
        for (0 => int i; i < pieces.size(); i++) {
            if (i > 0) separator +=> text;
            pieces[i] +=> text;
        }
        return text;
    }

    @doc "Return the words of text (split by spaces, tabs, and line breaks)"
    fun static string[] words(string text) {
        string found[0];
        "" => string word;
        for (0 => int i; i < text.length(); i++) {
            text.charAt(i) => int character;
            if (character == ' ' || character == '\t' || character == '\n' || character == '\r') {

                // Keep a copy, since the word is reused for the next one
                if (word != "") found << ("" + word);
                "" => word;
            }
            else text.substring(i, 1) +=> word;
        }
        if (word != "") found << ("" + word);
        return found;
    }

    // --------------------------------
    // Checks
    // --------------------------------

    @doc "Return true if text starts with a prefix"
    fun static int startsWith(string text, string prefix) {
        return prefix.length() <= text.length() && text.substring(0, prefix.length()) == prefix;
    }

    @doc "Return true if text ends with a suffix"
    fun static int endsWith(string text, string suffix) {
        return suffix.length() <= text.length() && text.substring(text.length() - suffix.length()) == suffix;
    }

    // --------------------------------
    // Shaping
    // --------------------------------

    @doc "Return text repeated a number of times"
    fun static string repeated(string text, int count) {
        "" => string result;
        repeat (Math.max(0, count) $ int) text +=> result;
        return result;
    }

    @doc "Return text padded at the start to a length (e.g. padStart('7', 3, '0') is '007')"
    fun static string padStart(string text, int length, string fill) { return padding(text, length, fill) + text; }

    @doc "Return text padded at the end to a length"
    fun static string padEnd(string text, int length, string fill) { return text + padding(text, length, fill); }

    // Return the fill repeated to make up the missing length
    @doc "(hidden)"
    fun static string padding(string text, int length, string fill) {
        length - text.length() => int missing;
        if (missing <= 0 || fill == "") return "";
        return repeated(fill, missing / fill.length() + 1).substring(0, missing);
    }

    @doc "Return text with its first letter in upper case and the rest in lower case"
    fun static string capitalize(string text) {
        if (text == "") return text;
        return text.substring(0, 1).upper() + text.substring(1).lower();
    }

    @doc "Return text cut to a length, ending in ... when it was longer"
    fun static string truncate(string text, int length) {
        "..." => string ellipsis;
        if (text.length() <= length) return text;
        if (length <= ellipsis.length()) return ellipsis.substring(0, Math.max(0, length) $ int);
        return text.substring(0, length - ellipsis.length()) + ellipsis;
    }

    @doc "Return the lines of text wrapped to a width in characters (breaking long words)"
    fun static string[] wrap(string text, int width) {
        string lines[0];
        "" => string line;
        Math.max(1, width) $ int => width;
        for (string word : words(text)) {

            // Break words longer than a line
            while (word.length() > width) {
                if (line != "") { lines << ("" + line); "" => line; }
                lines << word.substring(0, width);
                word.substring(width) => word;
            }

            // Start a new line when the word doesn't fit
            if (line == "") word => line;
            else if (line.length() + 1 + word.length() <= width) " " + word +=> line;
            else { lines << ("" + line); word => line; }
        }
        if (line != "") lines << ("" + line);
        return lines;
    }

    // --------------------------------
    // File Paths
    // --------------------------------

    @doc "Return the folder of a path, ending in a slash (e.g. 'sounds/' for 'sounds/jump.wav')"
    fun static string folder(string path) { return path.substring(0, path.rfind("/") + 1); }

    @doc "Return the file name of a path (e.g. 'jump.wav' for 'sounds/jump.wav')"
    fun static string base(string path) { return path.substring(path.rfind("/") + 1); }

    @doc "Return the extension of a path without its dot (e.g. 'wav' for 'sounds/jump.wav')"
    fun static string extension(string path) {
        base(path) => string name;
        name.rfind(".") => int dot;
        if (dot <= 0) return "";
        return name.substring(dot + 1);
    }
}
