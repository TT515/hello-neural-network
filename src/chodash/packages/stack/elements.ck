@import "../../core/utils.ck"

// --------------------------------
// Scene Elements (simple building blocks for scene roots)
// --------------------------------

@doc "A StackPanel is a flat-colored rectangle sized in world units (optionally with rounded corners)"
public class StackPanel extends GMesh {

    // Geometry of a square panel
    @doc "(hidden)"
    PlaneGeometry plane;

    // Geometry of a rounded panel
    @doc "(hidden)"
    PolygonGeometry rounded;

    // Material of the panel (read it through color and alpha)
    @doc "(hidden)"
    FlatMaterial flat;

    @doc "The size of the panel in world units (set it through resize)."
    vec2 size;

    @doc "The corner radius of the panel in world units (set it through round)."
    float radius;

    @doc "Construct a white panel 1 unit wide and tall."
    fun @construct() { this(@(1, 1), @(1, 1, 1)); }

    @doc "Construct a panel with a size and color."
    fun @construct(vec2 size, vec3 color) { mat(flat); flat.color(color); size => this.size; build(); }

    @doc "Construct a panel with a size, color, and alpha."
    fun @construct(vec2 size, vec3 color, float opacity) { this(size, color); alpha(opacity); }

    @doc "Set the color of the panel."
    fun void color(vec3 c) { flat.color(c); }

    @doc "Return the color of the panel."
    fun vec3 color() { return flat.color(); }

    @doc "Set the alpha of the panel (marking it transparent below 1)."
    fun void alpha(float a) { flat.alpha(a); if (a < 1) flat.transparent(true); }

    @doc "Return the alpha of the panel."
    fun float alpha() { return flat.alpha(); }

    @doc "Resize the panel in world units (and return the panel for chaining)."
    fun StackPanel resize(vec2 size) { size => this.size; build(); return this; }

    @doc "Round the corners of the panel by a radius in world units (and return the panel for chaining)."
    fun StackPanel round(float radius) { Math.max(0, radius) => this.radius; build(); return this; }

    // Rebuild the geometry (so the scale stays free for tweens)
    @doc "(hidden)"
    fun void build() {
        if (radius <= 0) { plane.build(size.x, size.y, 1, 1); geo(plane); return; }
        rounded.build(ChodashUtils.roundedRectangle(size, radius));
        geo(rounded);
    }
}

@doc "A StackLabel is centered text (in the built-in monospace font, optionally wrapped to a width)"
public class StackLabel extends GText {

    @doc "Construct a label with a message (at a font size of 0.25)."
    fun @construct(string message) { this(message, 0.25); }

    @doc "Construct a label with a message and font size."
    fun @construct(string message, float fontSize) { font("chugl:cousine-regular"); text(message); size(fontSize); }

    @doc "Construct a label with a message and font size, wrapped to a width (with every line centered)."
    fun @construct(string message, float fontSize, float width) { this(message, fontSize); maxWidth(width); align(1); }
}

@doc "A StackImage shows a picture from a file (sized by height, keeping its aspect ratio)"
public class StackImage extends GMesh {

    // Geometry of the image
    @doc "(hidden)"
    PlaneGeometry plane;

    // Material of the image (read it through color and alpha)
    @doc "(hidden)"
    FlatMaterial flat;

    // Sampler of the texture (set it through pixelated and smooth)
    @doc "(hidden)"
    TextureSampler sampler;

    @doc "The texture of the image (or null if the file could not be loaded)."
    Texture @ texture;

    @doc "The file path of the image."
    string path;

    @doc "Whether the file was loaded (missing files show as magenta)."
    int isLoaded;

    @doc "The size of the image in world units (from the height and aspect ratio)."
    vec2 size;

    @doc "The height of the image in world units (set it through resize)."
    float height;

    // Column of the sprite sheet cell (set it through cell)
    @doc "(hidden)"
    int col;

    // Row of the sprite sheet cell (set it through cell)
    @doc "(hidden)"
    int row;

    // Columns of the sprite sheet (0 columns shows the whole image)
    @doc "(hidden)"
    int cols;

    // Rows of the sprite sheet (set it through cell)
    @doc "(hidden)"
    int rows;

    @doc "Construct an image from a file (1 unit tall)."
    fun @construct(string path) { this(path, 1); }

    @doc "Construct an image from a file with a height in world units."
    fun @construct(string path, float height) {
        path => this.path;
        height => this.height;
        mat(flat);
        flat.transparent(true);
        smooth();
        ChodashUtils.texture(path) @=> texture;
        if (texture == null) {
            <<<"StackImage: could not load", path>>>;
            flat.color(@(1, 0, 1));
        } else {
            true => isLoaded;
            flat.colorMap(texture);
        }
        build();
    }

    @doc "Set the tint of the image."
    fun void color(vec3 c) { flat.color(c); }

    @doc "Return the tint of the image."
    fun vec3 color() { return flat.color(); }

    @doc "Set the alpha of the image."
    fun void alpha(float a) { flat.alpha(a); }

    @doc "Return the alpha of the image."
    fun float alpha() { return flat.alpha(); }

    @doc "Resize the image to a height in world units, keeping its aspect ratio (and return the image for chaining)."
    fun StackImage resize(float height) { height => this.height; build(); return this; }

    @doc "Size the image by pixels per world unit, e.g. 16 for crisp pixel art (and return the image for chaining)."
    fun StackImage fitPixels(float pixelsPerUnit) {
        if (!isLoaded || pixelsPerUnit <= 0) return this;
        return resize(texture.height() / (rows > 0 ? rows : 1) / pixelsPerUnit);
    }

    @doc "Sample the image crisply, for pixel art (and return the image for chaining)."
    fun StackImage pixelated() { return filter(TextureSampler.Filter_Nearest); }

    @doc "Sample the image smoothly, for photos and paintings (and return the image for chaining)."
    fun StackImage smooth() { return filter(TextureSampler.Filter_Linear); }

    // Set the filter of the sampler (use pixelated or smooth)
    @doc "(hidden)"
    fun StackImage filter(int mode) {
        mode => sampler.filterMin;
        mode => sampler.filterMag;
        TextureSampler.Wrap_Clamp => sampler.wrapU;
        TextureSampler.Wrap_Clamp => sampler.wrapV;
        flat.sampler(sampler);
        return this;
    }

    @doc "Show one cell of a sprite sheet, counting columns and rows from the top-left (and return the image for chaining)."
    fun StackImage cell(int col, int row, int cols, int rows) {
        col => this.col; row => this.row; cols => this.cols; rows => this.rows;
        build();
        return this;
    }

    // Rebuild the geometry at the image's aspect ratio (and the UVs of the cell)
    @doc "(hidden)"
    fun void build() {
        1.0 => float aspect;
        if (isLoaded && texture.height() > 0) texture.width() $ float / texture.height() => aspect;
        if (cols > 0 && rows > 0) (rows $ float / cols) *=> aspect;
        @(height * aspect, height) => size;
        plane.build(size.x, size.y, 1, 1);
        if (cols > 0 && rows > 0) {
            plane.uvs() @=> vec2 uvs[];
            col $ float / cols => float u0;
            (col + 1) $ float / cols => float u1;
            1 - (row + 1) $ float / rows => float v0;
            1 - row $ float / rows => float v1;
            for (0 => int i; i < uvs.size(); i++) @(u0 + uvs[i].x * (u1 - u0), v0 + uvs[i].y * (v1 - v0)) => uvs[i];
            plane.uvs(uvs);
        }
        geo(plane);
    }
}
