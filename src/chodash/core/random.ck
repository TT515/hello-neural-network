// Seeded random number generator
public class Chorandom {

    // State of the generator (xorshift kept within 32 bits, computed since ChucK reads integer literals as 32-bit)
    (1 << 32) - 1 => static int MASK;
    int state;
    fun @construct() { seed(Math.random()); }
    fun @construct(int value) { seed(value); }

    // Restart the generator from a seed (the same seed always gives the same numbers)
    fun void seed(int value) {
        (value * 1103515245 + 1013904223) & MASK => state;
        if (state == 0) 1 => state;
        repeat (4) step();
    }

    // Return the next raw 32-bit value
    fun int step() {
        state ^ ((state << 13) & MASK) => state;
        state ^ (state >> 17) => state;
        state ^ ((state << 5) & MASK) => state;
        return state;
    }

    // --------------------------------
    // Numbers
    // --------------------------------

    // Return a float in [0, 1)
    fun float random() { return step() / 4294967296.0; }

    // Return a float in [a, b)
    fun float range(float a, float b) { return a + (b - a) * random(); }

    // Return an integer in [a, b] (inclusive)
    fun int integer(int a, int b) { return a + index(b - a + 1); }

    // Return an index in [0, size)
    fun int index(int size) { return Math.floor(random() * size) $ int; }

    // Return true with a probability (e.g. 0.25 for one in four)
    fun int chance(float p) { return random() < p; }

    // Return a normally distributed float (Box-Muller)
    fun float gaussian(float mean, float deviation) {
        Math.max(random(), 1e-12) => float u;
        random() => float v;
        return mean + deviation * Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * v);
    }

    // --------------------------------
    // Vectors
    // --------------------------------

    // Return a point uniformly inside a circle
    fun vec2 inCircle(float radius) {
        radius * Math.sqrt(random()) => float r;
        2 * Math.PI * random() => float theta;
        return @(r * Math.cos(theta), r * Math.sin(theta));
    }

    // Return a random unit vector in 2D or 3D
    fun vec2 direction() {
        2 * Math.PI * random() => float theta;
        return @(Math.cos(theta), Math.sin(theta));
    }
    fun vec3 direction3() {
        range(-1, 1) => float z;
        2 * Math.PI * random() => float theta;
        Math.sqrt(1 - z * z) => float r;
        return @(r * Math.cos(theta), r * Math.sin(theta), z);
    }
}
