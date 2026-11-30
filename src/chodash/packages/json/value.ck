@doc "A JsonValue is one value of a JSON document (null, bool, number, string, array, or object)"
public class JsonValue {

    // --------------------------------
    // Types of values
    // --------------------------------

    // Use isNull() instead
    @doc "(hidden)"
    0 => static int NULL_VALUE;

    // Use isBool() instead
    @doc "(hidden)"
    1 => static int BOOL;

    // Use isNumber() instead
    @doc "(hidden)"
    2 => static int NUMBER;

    // Use isString() instead
    @doc "(hidden)"
    3 => static int STRING;

    // Use isArray() instead
    @doc "(hidden)"
    4 => static int ARRAY;

    // Use isObject() instead
    @doc "(hidden)"
    5 => static int OBJECT;

    // --------------------------------
    // Contents of values
    // --------------------------------

    // Type of the value (read it through the is functions)
    @doc "(hidden)"
    int type;

    // Value of a bool (read it through asBool and getBool)
    @doc "(hidden)"
    int boolean;

    // Value of a number (read it through asFloat, asInt, getFloat, and getInt)
    @doc "(hidden)"
    float number;

    // Value of a string (read it through asString and getString)
    @doc "(hidden)"
    string text;

    // Items of an array (read them through at and size)
    @doc "(hidden)"
    JsonValue @ items[0];

    // Fields of an object (read them through get, has, and keys)
    @doc "(hidden)"
    JsonValue @ fields[0];

    // Keys of an object in the order they were added (read them through keys)
    @doc "(hidden)"
    string order[0];

    // --------------------------------
    // Creation of values
    // --------------------------------

    @doc "Create an empty object."
    fun static JsonValue object() { JsonValue v; OBJECT => v.type; return v; }

    @doc "Create an empty array."
    fun static JsonValue array() { JsonValue v; ARRAY => v.type; return v; }

    @doc "Create a null value."
    fun static JsonValue none() { JsonValue v; NULL_VALUE => v.type; return v; }

    @doc "Create a Json value from a string."
    fun static JsonValue of(string s) { JsonValue v; STRING => v.type; s => v.text; return v; }

    @doc "Create a Json value from a float."
    fun static JsonValue of(float f) { JsonValue v; NUMBER => v.type; f => v.number; return v; }

    @doc "Create a Json value from an integer."
    fun static JsonValue of(int i) { return of(i $ float); }

    @doc "Create a Json array of two numbers from a vec2."
    fun static JsonValue of(vec2 p) { return array().push(p.x).push(p.y); }

    @doc "Create a Json array of three numbers from a vec3."
    fun static JsonValue of(vec3 p) { return array().push(p.x).push(p.y).push(p.z); }

    @doc "Create a Json value from a bool."
    fun static JsonValue ofBool(int b) { JsonValue v; BOOL => v.type; (b != 0) => v.boolean; return v; }

    // --------------------------------
    // Building
    // --------------------------------

    @doc "Set a field of an object to a value (and return the object for chaining)."
    fun JsonValue set(string key, JsonValue value) {
        if (!fields.isInMap(key)) order << ("" + key);
        value @=> fields[key];
        return this;
    }

    @doc "Set a field of an object to a string (and return the object for chaining)."
    fun JsonValue set(string key, string value) { return set(key, of(value)); }

    @doc "Set a field of an object to a number (and return the object for chaining)."
    fun JsonValue set(string key, float value) { return set(key, of(value)); }

    @doc "Set a field of an object to an integer (and return the object for chaining)."
    fun JsonValue set(string key, int value) { return set(key, of(value)); }

    @doc "Set a field of an object to a vec2, stored as an array (and return the object for chaining)."
    fun JsonValue set(string key, vec2 value) { return set(key, of(value)); }

    @doc "Set a field of an object to a vec3, stored as an array (and return the object for chaining)."
    fun JsonValue set(string key, vec3 value) { return set(key, of(value)); }

    @doc "Set a field of an object to a bool (and return the object for chaining)."
    fun JsonValue setBool(string key, int value) { return set(key, ofBool(value)); }

    @doc "Add a value to the end of an array (and return the array for chaining)."
    fun JsonValue push(JsonValue value) { items << value; return this; }

    @doc "Add a string to the end of an array (and return the array for chaining)."
    fun JsonValue push(string value) { return push(of(value)); }

    @doc "Add a number to the end of an array (and return the array for chaining)."
    fun JsonValue push(float value) { return push(of(value)); }

    @doc "Add an integer to the end of an array (and return the array for chaining)."
    fun JsonValue push(int value) { return push(of(value)); }

    @doc "Add a vec2 to the end of an array, stored as an array (and return the array for chaining)."
    fun JsonValue push(vec2 value) { return push(of(value)); }

    @doc "Add a vec3 to the end of an array, stored as an array (and return the array for chaining)."
    fun JsonValue push(vec3 value) { return push(of(value)); }

    @doc "Add a bool to the end of an array (and return the array for chaining)."
    fun JsonValue pushBool(int value) { return push(ofBool(value)); }

    @doc "Remove a field of an object."
    fun void remove(string key) {
        if (!fields.isInMap(key)) return;
        fields.erase(key);
        for (0 => int i; i < order.size(); i++) if (order[i] == key) { order.erase(i); break; }
    }

    // --------------------------------
    // Reading
    // --------------------------------

    @doc "Return true if the value is null."
    fun int isNull() { return type == NULL_VALUE; }

    @doc "Return true if the value is a bool."
    fun int isBool() { return type == BOOL; }

    @doc "Return true if the value is a number."
    fun int isNumber() { return type == NUMBER; }

    @doc "Return true if the value is a string."
    fun int isString() { return type == STRING; }

    @doc "Return true if the value is an array."
    fun int isArray() { return type == ARRAY; }

    @doc "Return true if the value is an object."
    fun int isObject() { return type == OBJECT; }

    @doc "Return the number of items (arrays) or fields (objects), or 0 for anything else."
    fun int size() {
        if (type == ARRAY) return items.size();
        if (type == OBJECT) return order.size();
        return 0;
    }

    @doc "Return the keys of an object (in the order they were added)."
    fun string[] keys() { string copy[0]; for (string key : order) copy << key; return copy; }

    @doc "Return true if an object has a field."
    fun int has(string key) { return type == OBJECT && fields.isInMap(key); }

    @doc "Return a field of an object (or null if it is missing)."
    fun JsonValue get(string key) { if (!has(key)) return null; return fields[key]; }

    @doc "Return an item of an array (or null if it is out of range)."
    fun JsonValue at(int index) {
        if (type != ARRAY || index < 0 || index >= items.size()) return null;
        return items[index];
    }

    @doc "Return a nested value by a dotted path, with numbers for array items (e.g. 'player.pos.0'), or null."
    fun JsonValue path(string dotted) {
        this @=> JsonValue current;
        0 => int start;
        while (current != null && start < dotted.length()) {
            dotted.find(".", start) => int end;
            if (end < 0) dotted.length() => end;
            "" => string key;
            if (end > start) dotted.substring(start, end - start) => key;
            if (current.isArray()) current.at(Std.atoi(key)) @=> current;
            else current.get(key) @=> current;
            end + 1 => start;
        }
        return current;
    }

    @doc "Return the value as a number (or a default if it is not a number)."
    fun float asFloat(float fallback) { return type == NUMBER ? number : fallback; }

    @doc "Return the value as a rounded integer (or a default if it is not a number)."
    fun int asInt(int fallback) { return type == NUMBER ? Math.round(number) $ int : fallback; }

    @doc "Return the value as a string (or a default if it is not a string)."
    fun string asString(string fallback) { return type == STRING ? text : fallback; }

    @doc "Return the value as a bool (or a default if it is not a bool)."
    fun int asBool(int fallback) { return type == BOOL ? boolean : fallback; }

    @doc "Return the value as a vec2 from an array of numbers (or a default if it is not one)."
    fun vec2 asVec2(vec2 fallback) {
        if (type != ARRAY || items.size() < 2) return fallback;
        return @(items[0].asFloat(fallback.x), items[1].asFloat(fallback.y));
    }

    @doc "Return the value as a vec3 from an array of numbers (or a default if it is not one)."
    fun vec3 asVec3(vec3 fallback) {
        if (type != ARRAY || items.size() < 3) return fallback;
        return @(items[0].asFloat(fallback.x), items[1].asFloat(fallback.y), items[2].asFloat(fallback.z));
    }

    @doc "Read a field of an object as a number (or a default if it is missing or the wrong type)."
    fun float getFloat(string key, float fallback) { get(key) @=> JsonValue v; return v == null ? fallback : v.asFloat(fallback); }

    @doc "Read a field of an object as a rounded integer (or a default if it is missing or the wrong type)."
    fun int getInt(string key, int fallback) { get(key) @=> JsonValue v; return v == null ? fallback : v.asInt(fallback); }

    @doc "Read a field of an object as a string (or a default if it is missing or the wrong type)."
    fun string getString(string key, string fallback) { get(key) @=> JsonValue v; return v == null ? fallback : v.asString(fallback); }

    @doc "Read a field of an object as a bool (or a default if it is missing or the wrong type)."
    fun int getBool(string key, int fallback) { get(key) @=> JsonValue v; return v == null ? fallback : v.asBool(fallback); }

    @doc "Read a field of an object as a vec2 (or a default if it is missing or the wrong type)."
    fun vec2 getVec2(string key, vec2 fallback) { get(key) @=> JsonValue v; return v == null ? fallback : v.asVec2(fallback); }

    @doc "Read a field of an object as a vec3 (or a default if it is missing or the wrong type)."
    fun vec3 getVec3(string key, vec3 fallback) { get(key) @=> JsonValue v; return v == null ? fallback : v.asVec3(fallback); }
}
