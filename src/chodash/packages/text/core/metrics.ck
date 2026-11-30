@doc "TextMetrics reads the character data of a .ttf font"
public class TextMetrics {

    // --------------------------------
    // Fonts
    // --------------------------------

    // Metrics of every font read so far
    @doc "(hidden)"
    static TextMetrics @ fonts[0];

    @doc "Return the metrics of a font (or ChugL's default font)"
    fun static TextMetrics get(string font) {
        fontFile(font) => string path;
        if (fonts.isInMap(path)) return fonts[path];
        TextMetrics metrics;
        metrics.load(path);
        if (!metrics.isLoaded && path != fontFile("")) {
            <<< "TextMetrics: could not read", font, "so using Cousine" >>>;
            return get("");
        }
        metrics @=> fonts[path];
        return metrics;
    }

    @doc "Return the file of a font (or ChugL's default font)"
    fun static string fontFile(string font) {
        me.dir() + "fonts/" => string folder;
        if (font == "" || font == "chugl:cousine-regular") return folder + "Cousine-Regular.ttf";
        if (font == "chugl:karla-regular") return folder + "Karla-Regular.ttf";
        if (font == "chugl:proggy-clean") return folder + "ProggyClean.ttf";
        if (font == "chugl:proggy-tiny") return folder + "ProggyTiny.ttf";
        return font;
    }

    @doc "The font file the metrics come from"
    string path;

    @doc "Height of capital letters above the baseline in em"
    float capHeight;

    // --------------------------------
    // Characters
    // --------------------------------

    @doc "Whether the metrics have loaded"
    int isLoaded;

    // Read the width and corner of a character from the font
    @doc "(hidden)"
    fun void measure(int character) {
        character + "" => string key;
        if (widths.isInMap(key)) return;
        shapeIndex(character) => int index;

        // Read the width (based on index or the last value)
        widthTable + (Math.clampi(index, 0, widthCount - 1)) * 4 => int entry;
        (read(entry, 2) $ float) / unitsPerEm => widths[key];

        // Read the corner from the start (empty shapes have none)
        @(0, 0) => corners[key];
        if (shapeOffsets < 0 || shapeTable < 0) return;
        shapeStart(index) => int start;
        if (shapeStart(index + 1) > start) @(readSigned(shapeTable + start + 2), readSigned(shapeTable + start + 4)) / (unitsPerEm $ float) => corners[key];
    }

    // Character Corner
    @doc "(hidden)"
    vec2 corners[0];

    @doc "Return the bottom-left corner of a character's shape in em"
    fun vec2 characterCorner(int character) {
        if (!isLoaded) return @(0, 0);
        measure(character);
        character + "" => string key;
        return corners[key];
    }

    // Character Width
    @doc "(hidden)"
    float widths[0];

    @doc "Return the width of a character (in em)."
    fun float characterWidth(int character) {
        if (!isLoaded) return 0;
        measure(character);
        character + "" => string key;
        return widths[key];
    }

    // String Width
    @doc "Return the width of a string multiplied by a scale"
    fun float width(string text, float scale) {
        0.0 => float total;
        for (0 => int i; i < text.length(); i++) characterWidth(text.charAt(i)) +=> total;
        return total * scale;
    }

    // --------------------------------
    // Font File
    // --------------------------------

    // A .ttf file starts with a list of tables, each with a 4-letter name and a position.
    // • head = header
    // • hhea = horizontal header
    // • hmtx = horizontal metrics (widths)
    // • cmap = character map (turns characters into shape indices)
    // • loca = shape offsets (where each shape starts)
    // • glyf = shapes (the shapes themselves)

    // File reader
    @doc "(hidden)"
    FileIO file;

    // Font units in one em
    @doc "(hidden)"
    int unitsPerEm;

    // Number of entries in the width table
    @doc "(hidden)"
    int widthCount;

    // Whether shape offsets are 16-bit or 32-bit
    @doc "(hidden)"
    int hasLongOffsets;

    // Where each table starts in the file (-1 if missing)
    @doc "(hidden)"
    -1 => int widthTable;

    // Where each shape starts in the shape table (-1 if missing)
    @doc "(hidden)"
    -1 => int shapeOffsets;

    // Where the shape table starts in the file (-1 if missing)
    @doc "(hidden)"
    -1 => int shapeTable;

    // Where the character map starts in the file (-1 if missing)
    @doc "(hidden)"
    -1 => int characterMap;

    // Open a font file and read through its values
    @doc "(hidden)"
    fun void load(string path) {
        path => this.path;
        if (path == "" || !file.open(path, FileIO.READ | FileIO.BINARY)) return;
        -1 => int header;
        -1 => int horizontalHeader;
        -1 => int mapTable;

        // Read through every table
        4 => int COUNT_BYTE;
        read(COUNT_BYTE, 2) => int tableCount;
        for (0 => int i; i < tableCount; i++) {
            12 => int TABLE_BYTE;
            TABLE_BYTE + i * 16 => int record;
            tableName(record) => string name;

            // Keep where each table we need starts
            read(record + 8, 4) => int offset;
            if (name == "head") offset => header;
            if (name == "hhea") offset => horizontalHeader;
            if (name == "hmtx") offset => widthTable;
            if (name == "cmap") offset => mapTable;
            if (name == "loca") offset => shapeOffsets;
            if (name == "glyf") offset => shapeTable;
        }

        if (header < 0 || horizontalHeader < 0 || widthTable < 0 || mapTable < 0) return;

        18 => int UNITS_PER_EM_BYTE;
        read(header + UNITS_PER_EM_BYTE, 2) => unitsPerEm;

        50 => int LONG_OFFSETS_BYTE;
        read(header + LONG_OFFSETS_BYTE, 2) => hasLongOffsets;

        34 => int WIDTH_COUNT_BYTE;
        read(horizontalHeader + WIDTH_COUNT_BYTE, 2) => widthCount;
        if (unitsPerEm <= 0 || widthCount <= 0) return;

        // Find the Unicode character map among the font's maps
        read(mapTable + 2, 2) => int mapCount;
        for (0 => int i; i < mapCount; i++) {
            mapTable + 4 + i * 8 => int record;
            read(record, 2) => int platform;
            read(record + 2, 2) => int encoding;
            mapTable + read(record + 4, 4) => int map;
            if ((platform == 0 || (platform == 3 && encoding <= 1)) && read(map, 2) == 4) map => characterMap;
        }

        // Fonts need a character map and shapes
        (characterMap >= 0 && shapeOffsets >= 0 && shapeTable >= 0) => isLoaded;
        if (!isLoaded) return;

        // Measure the height of capitals from the top of the H
        8 => int SHAPE_TOP_BYTE;
        (readSigned(shapeTable + shapeStart(shapeIndex('H')) + SHAPE_TOP_BYTE) $ float) / unitsPerEm => capHeight;
    }

    // Return the index of a character's shape (0 if the font doesn't have it)
    @doc "(hidden)"
    fun int shapeIndex(int character) {

        // Find the four lists of the map
        read(characterMap + 6, 2) => int rangesSize;
        characterMap + 14 => int ends;
        ends + rangesSize + 2 => int starts;
        starts + rangesSize => int deltas;
        deltas + rangesSize => int offsets;

        // Iterate over all ranges to find the character
        for (0 => int i; i < rangesSize; 2 +=> i) {
            if (read(ends + i, 2) < character) continue;

            // Find the first character in the range
            read(starts + i, 2) => int first;
            if (first > character) return 0;

            // No offset means index = character + delta (wrapped to 16 bits)
            readSigned(deltas + i) => int delta;
            read(offsets + i, 2) => int offset;
            if (offset == 0) return (character + delta) & 0xffff;

            // Offset means index = look up + delta (wrapped to 16 bits)
            read(offsets + i + offset + (character - first) * 2, 2) => int index;
            if (index == 0) return 0;
            return (index + delta) & 0xffff;
        }
        return 0;
    }

    // Return where a shape starts in the shape table
    @doc "(hidden)"
    fun int shapeStart(int index) {
        if (hasLongOffsets) return read(shapeOffsets + index * 4, 4);
        return read(shapeOffsets + index * 2, 2) * 2;
    }

    // Read a number of 1, 2, or 4 bytes (big-endian)
    @doc "(hidden)"
    fun int read(int offset, int bytes) {
        file.seek(offset);
        0 => int value;
        repeat (bytes) (value << 8) | (file.readInt(IO.INT8) & 0xff) => value;
        return value;
    }

    // Read a signed 2-byte number (negative/positive)
    @doc "(hidden)"
    fun int readSigned(int offset) { read(offset, 2) => int value; return value >= 32768 ? value - 65536 : value; }

    // Return the name of a table in the font file
    @doc "(hidden)"
    fun string tableName(int offset) {
        "    " => string name;
        for (0 => int i; i < 4; i++) name.setCharAt(i, read(offset + i, 1));
        return name;
    }
}
