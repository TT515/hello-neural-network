@doc "ChodashUtils holds the helpers shared by every package (lists of strings and key names)"
public class ChodashUtils {

    // --------------------------------
    // String Helpers
    // --------------------------------

    @doc "Return the index of a string in a list (or -1)."
    fun static int find(string list[], string item) {
        for (0 => int i; i < list.size(); i++) {
            if (list[i] == item) return i;
        }
        return -1;
    }

    @doc "Return true if a string is in a list."
    fun static int has(string list[], string item){
        return find(list, item) > -1;
    }

    @doc "Add a string to a list if it is not already there (and return true if it was added)."
    fun static int addString(string list[], string item){
        find(list, item) => int index;
        if (index < 0) list << item;
        return index < 0;
    }

    @doc "Remove a string from a list if it is there (and return true if it was removed)."
    fun static int eraseString(string list[], string item){
        find(list, item) => int index;
        if (index > -1) list.erase(index);
        return index > -1;
    }

    // --------------------------------
    // String Names
    // --------------------------------

    @doc "Return the name of a key from its key code (e.g. Space, Left Shift, F1, or A)."
    fun static string keyName(int key) {

        // Handle special keys
        if (key == GWindow.KEY_SPACE) return "Space";
        if (key == GWindow.KEY_ENTER) return "Enter";
        if (key == GWindow.KEY_ESCAPE) return "Escape";
        if (key == GWindow.KEY_TAB) return "Tab";
        if (key == GWindow.KEY_BACKSPACE) return "Backspace";
        if (key == GWindow.KEY_UP) return "Up";
        if (key == GWindow.KEY_DOWN) return "Down";
        if (key == GWindow.KEY_LEFT) return "Left";
        if (key == GWindow.KEY_RIGHT) return "Right";
        if (key == GWindow.KEY_LEFTSHIFT) return "Left Shift";
        if (key == GWindow.KEY_RIGHTSHIFT) return "Right Shift";
        if (key == GWindow.KEY_LEFTCONTROL) return "Left Ctrl";
        if (key == GWindow.KEY_RIGHTCONTROL) return "Right Ctrl";
        if (key == GWindow.KEY_LEFTALT) return "Left Alt";
        if (key == GWindow.KEY_RIGHTALT) return "Right Alt";
        if (key == GWindow.KEY_LEFTSUPER) return "Left Super";
        if (key == GWindow.KEY_RIGHTSUPER) return "Right Super";

        // Handle function keys
        if (key >= GWindow.KEY_F1 && key <= GWindow.KEY_F25) return "F" + (key - GWindow.KEY_F1 + 1);

        // Handle printable characters
        if (key > GWindow.KEY_SPACE && key < 128) {
            " " => string name;
            name.setCharAt(0, key);
            return name;
        }
        return "Key " + key;
    }

    // --------------------------------
    // Screen Helpers
    // --------------------------------

    @doc "Return the world position of a screen point"
    fun static vec3 toWorld(vec2 screen, vec3 point) {
        GG.camera() @=> GCamera camera;
        camera.screenCoordToWorldPos(screen, 1) => vec3 near;
        camera.screenCoordToWorldPos(screen, 2) - near => vec3 ray;
        (point - near).dot(camera.forward()) / ray.dot(camera.forward()) => float distance;
        return near + ray * distance;
    }

    @doc "Return the world position of the cursor."
    fun static vec3 cursor(vec3 point) { return toWorld(GWindow.mousePos(), point); }

    // --------------------------------
    // Shape Helpers
    // --------------------------------

    // Points along each rounded corner
    @doc "(hidden)"
    8 => static int CORNER_STEPS;

    @doc "Return the outline of a rectangle centered on the origin, with corners rounded by a radius"
    fun static vec2[] roundedRectangle(vec2 size, float radius) {
        size * 0.5 => vec2 half;
        Math.min(Math.max(0, radius), Math.min(half.x, half.y)) => float r;
        if (r <= 0) return [@(half.x, -half.y), @(half.x, half.y), @(-half.x, half.y), @(-half.x, -half.y)];

        // Trace a quarter circle around each inner corner, counterclockwise from the bottom right
        [@(half.x - r, -half.y + r), @(half.x - r, half.y - r), @(-half.x + r, half.y - r), @(-half.x + r, -half.y + r)] @=> vec2 corners[];
        vec2 points[0];
        for (0 => int c; c < corners.size(); c++) {
            for (0 => int i; i <= CORNER_STEPS; i++) {
                (c - 1) * Math.PI / 2 + i * (Math.PI / 2) / CORNER_STEPS => float angle;
                points << corners[c] + @(Math.cos(angle), Math.sin(angle)) * r;
            }
        }
        return points;
    }

    // --------------------------------
    // Image Helpers
    // --------------------------------

    // Textures shared by every image (each file is only loaded once)
    @doc "(hidden)"
    static Texture @ textures[0];

    @doc "Load a texture from an image file once, flipped so the top of the file is the top of the image (or null if the file is missing)"
    fun static Texture texture(string path) {
        if (textures.isInMap(path)) return textures[path];
        FileIO file;
        if (!file.open(path, FileIO.READ)) return null;
        file.close();
        TextureLoadDesc desc;
        true => desc.flip_y;
        Texture.load(path, desc) @=> Texture loaded;
        loaded @=> textures[path];
        return loaded;
    }
}
