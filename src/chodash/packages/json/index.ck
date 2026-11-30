@import "value.ck"

@doc "Json class to load, parse, write, and save JSON files (as JsonValues)"
public class Json {

    @doc "The reason the last parse, load, or save failed (empty if it succeeded)."
    static string error;

    // ----------------------------------
    // Files
    // ----------------------------------

    @doc "Load and parse a JSON file (or null, with the reason in Json.error)."
    fun static JsonValue load(string path) {
        FileIO file;
        if (!file.open(path, FileIO.READ)) { "could not open " + path => error; return null; }
        "" => string source;
        while (file.more()) file.readLine() + "\n" +=> source;
        file.close();
        return parse(source);
    }

    @doc "Save a value as a pretty printed JSON file, and return true if it succeeded."
    fun static int save(JsonValue value, string path) { return save(value, path, true); }

    @doc "Save a value as a JSON file (pretty printed or compact), and return true if it succeeded."
    fun static int save(JsonValue value, string path, int pretty) {
        FileIO file;
        if (!file.open(path, FileIO.WRITE)) { "could not write " + path => error; return false; }
        file.write(stringify(value, pretty) + "\n");
        file.close();
        return true;
    }

    // ----------------------------------
    // Parsing
    // ----------------------------------

    // Text being parsed
    @doc "(hidden)"
    static string source;

    // Current position in the text being parsed
    @doc "(hidden)"
    static int pos;

    @doc "Parse JSON text (or null, with the reason in Json.error)."
    fun static JsonValue parse(string text) {
        text => source;
        0 => pos;
        "" => error;
        parseValue() @=> JsonValue value;
        if (value == null) return null;
        skipSpace();
        if (pos < source.length()) return fail("unexpected text after the value");
        return value;
    }

    // Parse any value at the current position
    @doc "(hidden)"
    fun static JsonValue parseValue() {
        skipSpace();
        peek() => int c;
        if (c == '{') return parseObject();
        if (c == '[') return parseArray();
        if (c == '"') {
            parseString() => string s;
            if (error != "") return null;
            return JsonValue.of(s);
        }
        if (c == '-' || (c >= '0' && c <= '9')) return parseNumber();
        if (match("true")) return JsonValue.ofBool(true);
        if (match("false")) return JsonValue.ofBool(false);
        if (match("null")) return JsonValue.none();
        if (c < 0) return fail("unexpected end of text");
        return fail("unexpected character");
    }

    // Parse an object of keys and values
    @doc "(hidden)"
    fun static JsonValue parseObject() {
        JsonValue.object() @=> JsonValue object;
        pos++;
        skipSpace();
        if (peek() == '}') { pos++; return object; }
        while (true) {
            skipSpace();
            if (peek() != '"') return fail("expected a key");
            parseString() => string key;
            if (error != "") return null;
            skipSpace();
            if (peek() != ':') return fail("expected ':'");
            pos++;
            parseValue() @=> JsonValue value;
            if (value == null) return null;
            object.set(key, value);
            skipSpace();
            if (peek() == ',') { pos++; continue; }
            if (peek() == '}') { pos++; return object; }
            return fail("expected ',' or '}'");
        }
        return null;
    }

    // Parse an array of values
    @doc "(hidden)"
    fun static JsonValue parseArray() {
        JsonValue.array() @=> JsonValue array;
        pos++;
        skipSpace();
        if (peek() == ']') { pos++; return array; }
        while (true) {
            parseValue() @=> JsonValue value;
            if (value == null) return null;
            array.push(value);
            skipSpace();
            if (peek() == ',') { pos++; continue; }
            if (peek() == ']') { pos++; return array; }
            return fail("expected ',' or ']'");
        }
        return null;
    }

    // Parse a quoted string (copying plain runs as-is, so unicode text survives)
    @doc "(hidden)"
    fun static string parseString() {
        pos++;
        "" => string out;
        pos => int start;
        while (pos < source.length()) {
            source.charAt(pos) => int c;
            if (c == '"') {
                source.substring(start, pos - start) +=> out;
                pos++;
                return out;
            }
            if (c == '\\') {
                source.substring(start, pos - start) +=> out;
                pos++;
                if (pos >= source.length()) break;
                source.charAt(pos) => int e;
                if (e == '"') out.appendChar('"');
                else if (e == '\\') out.appendChar('\\');
                else if (e == '/') out.appendChar('/');
                else if (e == 'b') out.appendChar(8);
                else if (e == 'f') out.appendChar(12);
                else if (e == 'n') out.appendChar(10);
                else if (e == 'r') out.appendChar(13);
                else if (e == 't') out.appendChar(9);
                else if (e == 'u') {
                    if (pos + 4 >= source.length()) { fail("bad unicode escape"); return ""; }
                    hex(source.substring(pos + 1, 4)) => int code;
                    if (code < 0) { fail("bad unicode escape"); return ""; }
                    utf8(code) +=> out;
                    4 +=> pos;
                }
                else { fail("bad escape"); return ""; }
                pos++;
                pos => start;
                continue;
            }
            if (c >= 0 && c < 32) { fail("control character in string"); return ""; }
            pos++;
        }
        fail("unterminated string");
        return "";
    }

    // Parse a number
    @doc "(hidden)"
    fun static JsonValue parseNumber() {
        pos => int start;
        0 => int digits;
        while (pos < source.length()) {
            source.charAt(pos) => int c;
            if (c >= '0' && c <= '9') digits++;
            else if (c != '-' && c != '+' && c != '.' && c != 'e' && c != 'E') break;
            pos++;
        }
        if (digits == 0) return fail("bad number");
        return JsonValue.of(Std.atof(source.substring(start, pos - start)));
    }

    // Return the character at the current position (or -1 at the end)
    @doc "(hidden)"
    fun static int peek() { return pos < source.length() ? source.charAt(pos) : -1; }
    // Skip spaces, tabs, and line breaks
    @doc "(hidden)"
    fun static void skipSpace() {
        while (pos < source.length()) {
            source.charAt(pos) => int c;
            if (c != ' ' && c != '\t' && c != '\n' && c != '\r') return;
            pos++;
        }
    }
    // Consume a word if it comes next (e.g. true, false, null)
    @doc "(hidden)"
    fun static int match(string word) {
        if (pos + word.length() > source.length()) return false;
        if (source.substring(pos, word.length()) != word) return false;
        word.length() +=> pos;
        return true;
    }
    // Record the first error (with its position) and return null
    @doc "(hidden)"
    fun static JsonValue fail(string reason) {
        if (error == "") reason + " at position " + pos => error;
        return null;
    }

    // Decode four hex digits (or -1)
    @doc "(hidden)"
    fun static int hex(string digits) {
        0 => int code;
        for (0 => int i; i < digits.length(); i++) {
            digits.charAt(i) => int c;
            16 *=> code;
            if (c >= '0' && c <= '9') c - '0' +=> code;
            else if (c >= 'a' && c <= 'f') c - 'a' + 10 +=> code;
            else if (c >= 'A' && c <= 'F') c - 'A' + 10 +=> code;
            else return -1;
        }
        return code;
    }

    // Encode a unicode code point as UTF-8
    @doc "(hidden)"
    fun static string utf8(int code) {
        "" => string out;
        if (code < 128) out.appendChar(code);
        else if (code < 2048) { out.appendChar(192 | (code >> 6)); out.appendChar(128 | (code & 63)); }
        else { out.appendChar(224 | (code >> 12)); out.appendChar(128 | ((code >> 6) & 63)); out.appendChar(128 | (code & 63)); }
        return out;
    }

    // ----------------------------------
    // Writing
    // ----------------------------------

    @doc "Return a value as compact JSON text."
    fun static string stringify(JsonValue value) { return stringify(value, false); }

    @doc "Return a value as JSON text (pretty printed with two-space indents, or compact)."
    fun static string stringify(JsonValue value, int pretty) { return write(value, pretty, 0); }

    // Write a value at an indent level
    @doc "(hidden)"
    fun static string write(JsonValue value, int pretty, int depth) {
        if (value == null || value.isNull()) return "null";
        if (value.isBool()) return value.boolean ? "true" : "false";
        if (value.isNumber()) return number(value.number);
        if (value.isString()) return quote(value.text);

        // Write arrays and objects (one entry per line when pretty)
        value.isArray() => int isArray;
        if (value.size() == 0) return isArray ? "[]" : "{}";
        pretty ? "\n" : "" => string newline;
        indent(pretty, depth + 1) => string inner;
        isArray ? "[" : "{" => string out;
        for (0 => int i; i < value.size(); i++) {
            newline + inner +=> out;
            if (isArray) write(value.items[i], pretty, depth + 1) +=> out;
            else {
                value.order[i] => string key;
                quote(key) + (pretty ? ": " : ":") + write(value.fields[key], pretty, depth + 1) +=> out;
            }
            if (i < value.size() - 1) "," +=> out;
        }
        return out + newline + indent(pretty, depth) + (isArray ? "]" : "}");
    }

    // Return the indent for a depth (only when pretty printing)
    @doc "(hidden)"
    fun static string indent(int pretty, int depth) {
        "" => string out;
        if (pretty) repeat (depth) "  " +=> out;
        return out;
    }
    // Write a number (whole numbers without decimals, and null for nan or infinity)
    @doc "(hidden)"
    fun static string number(float n) {
        if (Math.isnan(n) || Math.isinf(n)) return "null";
        if (n == Math.floor(n) && Math.fabs(n) < 1e15) return Std.itoa(n $ int);
        Std.ftoa(n, 10) => string s;
        while (s.length() > 1 && s.charAt(s.length() - 1) == '0') s.substring(0, s.length() - 1) => s;
        return s;
    }
    // Write a quoted string (escaping quotes, backslashes, and control characters)
    @doc "(hidden)"
    fun static string quote(string s) {
        "\"" => string out;
        0 => int start;
        for (0 => int i; i < s.length(); i++) {
            s.charAt(i) => int c;
            if (c == '"' || c == '\\' || (c >= 0 && c < 32)) {
                s.substring(start, i - start) +=> out;
                if (c == '"') "\\\"" +=> out;
                else if (c == '\\') "\\\\" +=> out;
                else if (c == 10) "\\n" +=> out;
                else if (c == 13) "\\r" +=> out;
                else if (c == 9) "\\t" +=> out;
                else "\\u00" + hexDigit(c / 16) + hexDigit(c % 16) +=> out;
                i + 1 => start;
            }
        }
        if (start < s.length()) s.substring(start, s.length() - start) +=> out;
        return out + "\"";
    }
    // Return one hex digit
    @doc "(hidden)"
    fun static string hexDigit(int d) { return "0123456789abcdef".substring(d, 1); }
}
