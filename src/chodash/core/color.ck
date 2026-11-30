@doc "Chocolor holds color helpers (web colors, HSV, mixing, and shading), all in ChuGL's linear color"
public class Chocolor {

    // --------------------------------
    // Making Colors
    // --------------------------------

    @doc "Return the color of a (web/sRGB) hex code like #0967d2"
    fun static vec3 hex(string code) {
        code.lower() => string digits;
        if (digits.charAt(0) == '#') digits.substring(1) => digits;
        return toLinear(@(hexChannel(digits, 0), hexChannel(digits, 2), hexChannel(digits, 4)) / 255.0);
    }

    @doc "Return the color of sRGB (web/hex) red, green, and blue values from 0 to 255"
    fun static vec3 rgb(int red, int green, int blue) { return toLinear(@(red, green, blue) / 255.0); }

    @doc "Return the color of a hue, saturation, and value from 0 to 1 (hue wraps around)"
    fun static vec3 hsv(float hue, float saturation, float value) {
        (hue - Math.floor(hue)) * 6 => float sector;
        sector $ int => int index;
        sector - index => float fraction;
        value * (1 - saturation) => float low;
        value * (1 - saturation * fraction) => float falling;
        value * (1 - saturation * (1 - fraction)) => float rising;
        vec3 web;
        if (index == 0) @(value, rising, low) => web;
        else if (index == 1) @(falling, value, low) => web;
        else if (index == 2) @(low, value, rising) => web;
        else if (index == 3) @(low, falling, value) => web;
        else if (index == 4) @(rising, low, value) => web;
        else @(value, low, falling) => web;
        return toLinear(web);
    }

    @doc "Return the sRGB (web/hex) value of a color, like #0967d2"
    fun static string toHex(vec3 color) {
        toSRGB(color) => vec3 web;
        return "#" + hexByte(web.x) + hexByte(web.y) + hexByte(web.z);
    }

    // --------------------------------
    // Changing Colors
    // --------------------------------

    @doc "Return the color between two colors (0 = the first, 1 = the second)"
    fun static vec3 mix(vec3 from, vec3 to, float amount) { return from + (to - from) * amount; }

    @doc "Return a color moved toward white by an amount from 0 to 1"
    fun static vec3 lighten(vec3 color, float amount) { return mix(color, @(1, 1, 1), amount); }

    @doc "Return a color moved toward black by an amount from 0 to 1"
    fun static vec3 darken(vec3 color, float amount) { return mix(color, @(0, 0, 0), amount); }

    // --------------------------------
    // Web and Linear Color
    // --------------------------------

    // Convert sRGB channels (0-1) into ChuGL's linear color (0-1)
    @doc "(hidden)"
    fun static vec3 toLinear(vec3 web) { return @(toLinear(web.x), toLinear(web.y), toLinear(web.z)); }

    @doc "(hidden)"
    fun static float toLinear(float value) {
        if (value <= 0.04045) return value / 12.92;
        return Math.pow((value + 0.055) / 1.055, 2.4);
    }

    // Convert ChuGL's linear color (0-1) into sRGB channels (0-1)
    @doc "(hidden)"
    fun static vec3 toSRGB(vec3 linear) { return @(toSRGB(linear.x), toSRGB(linear.y), toSRGB(linear.z)); }

    @doc "(hidden)"
    fun static float toSRGB(float value) {
        Math.clampf(value, 0, 1) => value;
        if (value <= 0.0031308) return value * 12.92;
        return 1.055 * Math.pow(value, 1 / 2.4) - 0.055;
    }

    // Read one channel of a hex code (two digits) as a number from 0 to 255
    @doc "(hidden)"
    fun static float hexChannel(string digits, int start) {
        "0123456789abcdef" => string hex;
        return hex.find(digits.substring(start, 1)) * 16 + hex.find(digits.substring(start + 1, 1));
    }

    // Write a channel from 0 to 1 as two hex digits
    @doc "(hidden)"
    fun static string hexByte(float value) {
        "0123456789abcdef" => string hex;
        Math.round(value * 255) $ int => int byte;
        return hex.substring(byte / 16, 1) + hex.substring(byte % 16, 1);
    }
}
