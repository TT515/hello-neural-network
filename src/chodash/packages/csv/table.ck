@doc "A CsvRow is one row of cells (read rows through CsvTable.row and CsvTable.get)"
public class CsvRow {

    @doc "The cells of the row, as text."
    string cells[0];

    @doc "Construct a CsvRow from cells (copying them)."
    fun @construct(string cells[]) { for (string cell : cells) this.cells << ("" + cell); }
}

@doc "A CsvTable is a table of rows (with an optional header of column names)"
public class CsvTable {

    // --------------------------------
    // Data
    // --------------------------------

    @doc "The column names of the table (empty if there is no header)."
    // Columns of the table (header row)
    string header[0];

    // Rows of the table (read them through row, get, and column)
    @doc "(hidden)"
    CsvRow data[0];

    // --------------------------------
    // Building
    // --------------------------------

    @doc "Set the column names (copying them)."
    fun void setHeader(string names[]) { header.clear(); for (string name : names) header << ("" + name); }

    @doc "Add a row of cells to the end of the table (copying them)."
    fun void addRow(string cells[]) { data << new CsvRow(cells); }

    // --------------------------------
    // Reading
    // --------------------------------

    @doc "Return the number of rows (not counting the header)."
    fun int rows() { return data.size(); }

    @doc "Return the number of columns (from the header, or else the first row)."
    fun int cols() {
        if (header.size() > 0) return header.size();
        return data.size() > 0 ? data[0].cells.size() : 0;
    }

    @doc "Return the index of a column by name (or -1)."
    fun int indexOf(string column) {
        for (0 => int i; i < header.size(); i++) if (header[i] == column) return i;
        return -1;
    }

    @doc "Return a cell as text by column index (or empty if it is out of range)."
    fun string get(int row, int col) {
        if (row < 0 || row >= data.size()) return "";
        if (col < 0 || col >= data[row].cells.size()) return "";
        return data[row].cells[col];
    }

    @doc "Return a cell as text by column name (or empty if it is out of range)."
    fun string get(int row, string column) { return get(row, indexOf(column)); }

    @doc "Return a cell as a number by column index (or 0 if it is empty)."
    fun float getFloat(int row, int col) { return getFloat(row, col, 0); }

    @doc "Return a cell as a number by column name (or 0 if it is empty)."
    fun float getFloat(int row, string column) { return getFloat(row, indexOf(column), 0); }

    @doc "Return a cell as a number by column index (or a default if it is empty)."
    fun float getFloat(int row, int col, float fallback) {
        get(row, col).trim() => string cell;
        return cell == "" ? fallback : Std.atof(cell);
    }

    @doc "Return a cell as a number by column name (or a default if it is empty)."
    fun float getFloat(int row, string column, float fallback) { return getFloat(row, indexOf(column), fallback); }

    @doc "Return a cell as a rounded integer by column index (or 0 if it is empty)."
    fun int getInt(int row, int col) { return Math.round(getFloat(row, col)) $ int; }

    @doc "Return a cell as a rounded integer by column name (or 0 if it is empty)."
    fun int getInt(int row, string column) { return getInt(row, indexOf(column)); }

    @doc "Return a copy of a row's cells (or an empty array if it is out of range)."
    fun string[] row(int index) {
        string cells[0];
        if (index >= 0 && index < data.size()) for (string cell : data[index].cells) cells << cell;
        return cells;
    }

    @doc "Return a whole column as numbers by index (e.g. for plotting a dataset)."
    fun float[] column(int col) { float values[0]; for (0 => int i; i < data.size(); i++) values << getFloat(i, col); return values; }

    @doc "Return a whole column as numbers by name (e.g. for plotting a dataset)."
    fun float[] column(string name) { return column(indexOf(name)); }

    @doc "Return a whole column as text by index."
    fun string[] columnText(int col) { string values[0]; for (0 => int i; i < data.size(); i++) values << get(i, col); return values; }

    @doc "Return a whole column as text by name."
    fun string[] columnText(string name) { return columnText(indexOf(name)); }
}
