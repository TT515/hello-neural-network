@import "table.ck"

@doc "Csv class to load, parse, write, and save CSV files (as CsvTables)"
public class Csv {

    @doc "The reason the last parse, load, or save failed (empty if it succeeded)."
    static string error;

    // ----------------------------------
    // Files
    // ----------------------------------

    @doc "Load and parse a CSV file, with the first row as the header (or null, with the reason in Csv.error)."
    fun static CsvTable load(string path) { return load(path, true, ","); }

    @doc "Load and parse a CSV file, with or without a header row (or null, with the reason in Csv.error)."
    fun static CsvTable load(string path, int hasHeader) { return load(path, hasHeader, ","); }

    @doc "Load and parse a CSV file with a delimiter (e.g. ';', '\"', or '\\t'), with or without a header row (or null, with the reason in Csv.error)."
    fun static CsvTable load(string path, int hasHeader, string delimiter) {
        FileIO file;
        if (!file.open(path, FileIO.READ)) { "could not open " + path => error; return null; }
        "" => string text;
        while (file.more()) file.readLine() + "\n" +=> text;
        file.close();
        return parse(text, hasHeader, delimiter);
    }

    @doc "Save a table as a CSV file, and return true if it succeeded."
    fun static int save(CsvTable table, string path) { return save(table, path, ","); }

    @doc "Save a table as a CSV file with a delimiter, and return true if it succeeded."
    fun static int save(CsvTable table, string path, string delimiter) {
        FileIO file;
        if (!file.open(path, FileIO.WRITE)) { "could not write " + path => error; return false; }
        file.write(stringify(table, delimiter));
        file.close();
        return true;
    }

    // ----------------------------------
    // Parsing
    // ----------------------------------

    @doc "Parse CSV text, with the first row as the header (quoted fields may contain delimiters, \"\" for quotes, and line breaks)."
    fun static CsvTable parse(string text) { return parse(text, true, ","); }

    @doc "Parse CSV text, with or without a header row."
    fun static CsvTable parse(string text, int hasHeader) { return parse(text, hasHeader, ","); }

    @doc "Parse CSV text with a delimiter, with or without a header row (or null, with the reason in Csv.error)."
    fun static CsvTable parse(string text, int hasHeader, string delimiter) {
        "" => error;
        CsvTable table;
        delimiter.charAt(0) => int delim;
        string cells[0];
        "" => string field;
        0 => int start;
        0 => int isQuoted;
        0 => int wasQuoted;

        for (0 => int i; i < text.length(); i++) {
            text.charAt(i) => int c;

            // Inside quotes, only a quote is special ("" is an escaped quote)
            if (isQuoted) {
                if (c != '"') continue;
                if (i > start) text.substring(start, i - start) +=> field;
                if (i + 1 < text.length() && text.charAt(i + 1) == '"') { "\"" +=> field; i++; }
                else false => isQuoted;
                i + 1 => start;
                continue;
            }

            // Outside quotes, handle quotes, delimiters, and line endings
            if (c == '"' && i == start && field == "") { true => isQuoted; true => wasQuoted; i + 1 => start; continue; }
            if (c != delim && c != '\n' && c != '\r') continue;
            if (i > start) text.substring(start, i - start) +=> field;
            cells << ("" + field);
            "" => field;
            false => wasQuoted;
            if (c == '\r' && i + 1 < text.length() && text.charAt(i + 1) == '\n') i++;
            if (c != delim) { addRow(table, cells, hasHeader); cells.clear(); }
            i + 1 => start;
        }

        // Finish the last field and row (ignoring a trailing line break)
        // (cells are copied, since ChucK strings are shared objects and the field is reused)
        if (isQuoted) { "unterminated quoted field" => error; return null; }
        if (start < text.length()) text.substring(start, text.length() - start) +=> field;
        if (field != "" || wasQuoted || cells.size() > 0) { cells << ("" + field); addRow(table, cells, hasHeader); }
        return table;
    }

    // Add a parsed row (the first row becomes the header if there is one)
    @doc "(hidden)"
    fun static void addRow(CsvTable table, string cells[], int hasHeader) {
        if (hasHeader && table.header.size() == 0 && table.rows() == 0) table.setHeader(cells);
        else table.addRow(cells);
    }

    // ----------------------------------
    // Writing
    // ----------------------------------

    @doc "Return a table as CSV text (quoting cells only when needed)."
    fun static string stringify(CsvTable table) { return stringify(table, ","); }

    @doc "Return a table as CSV text with a delimiter (quoting cells only when needed)."
    fun static string stringify(CsvTable table, string delimiter) {
        "" => string out;
        if (table.header.size() > 0) line(table.header, delimiter) +=> out;
        for (0 => int i; i < table.rows(); i++) line(table.data[i].cells, delimiter) +=> out;
        return out;
    }

    // Write one line of cells
    @doc "(hidden)"
    fun static string line(string cells[], string delimiter) {
        "" => string out;
        for (0 => int i; i < cells.size(); i++) {
            if (i > 0) delimiter +=> out;
            quote(cells[i], delimiter) +=> out;
        }
        return out + "\n";
    }
    // Quote a cell if it contains a delimiter, quote, or line break
    @doc "(hidden)"
    fun static string quote(string cell, string delimiter) {
        if (cell.find(delimiter) < 0 && cell.find("\"") < 0 && cell.find("\n") < 0 && cell.find("\r") < 0) return cell;
        "\"" => string out;
        for (0 => int i; i < cell.length(); i++) {
            cell.substring(i, 1) => string c;
            if (c == "\"") "\"\"" +=> out;
            else c +=> out;
        }
        return out + "\"";
    }
}
