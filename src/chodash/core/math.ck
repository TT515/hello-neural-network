@import "random.ck"

public class Chomath {

    // --------------------------------
    // Noise
    // --------------------------------

    // Permutation of the noise (built from the seed)
    static int perm[512];
    0 => static int isSeeded;

    // Rebuild the noise from a seed (the same seed always gives the same noise)
    fun static void seed(int value) {
        Chorandom rng(value);
        int p[256];
        for (0 => int i; i < 256; i++) i => p[i];
        for (255 => int i; i > 0; i--) {
            rng.index(i + 1) => int j;
            p[i] => int swap;
            p[j] => p[i];
            swap => p[j];
        }
        for (0 => int i; i < 512; i++) p[i % 256] => perm[i];
        true => isSeeded;
    }

    // Return smooth Perlin noise (roughly -1 to 1, and 0 at whole numbers)
    fun static float noise(float x) { return noise(x, 0, 0); }
    fun static float noise(float x, float y) { return noise(x, y, 0); }
    fun static float noise(float x, float y, float z) {
        if (!isSeeded) seed(0);

        // Find the unit cube around the point and the point within it
        (Math.floor(x) $ int) & 255 => int X;
        (Math.floor(y) $ int) & 255 => int Y;
        (Math.floor(z) $ int) & 255 => int Z;
        x - Math.floor(x) => float fx;
        y - Math.floor(y) => float fy;
        z - Math.floor(z) => float fz;
        fade(fx) => float u;
        fade(fy) => float v;
        fade(fz) => float w;

        // Hash the corners of the cube
        perm[X] + Y => int A;
        perm[A] + Z => int AA;
        perm[A + 1] + Z => int AB;
        perm[X + 1] + Y => int B;
        perm[B] + Z => int BA;
        perm[B + 1] + Z => int BB;

        // Blend the gradients of the eight corners
        mix(u, grad(perm[AA], fx, fy, fz), grad(perm[BA], fx - 1, fy, fz)) => float x1;
        mix(u, grad(perm[AB], fx, fy - 1, fz), grad(perm[BB], fx - 1, fy - 1, fz)) => float x2;
        mix(u, grad(perm[AA + 1], fx, fy, fz - 1), grad(perm[BA + 1], fx - 1, fy, fz - 1)) => float x3;
        mix(u, grad(perm[AB + 1], fx, fy - 1, fz - 1), grad(perm[BB + 1], fx - 1, fy - 1, fz - 1)) => float x4;
        return mix(w, mix(v, x1, x2), mix(v, x3, x4));
    }

    // Return layered noise for richer detail (e.g. terrain, clouds), still roughly -1 to 1
    fun static float fractal(float x, int octaves) { return fractal(x, 0, 0, octaves); }
    fun static float fractal(float x, float y, int octaves) { return fractal(x, y, 0, octaves); }
    fun static float fractal(float x, float y, float z, int octaves) {
        0.0 => float sum;
        0.0 => float total;
        1.0 => float amplitude;
        1.0 => float frequency;
        repeat (Math.max(1, octaves) $ int) {
            amplitude * noise(x * frequency, y * frequency, z * frequency) +=> sum;
            amplitude +=> total;
            0.5 *=> amplitude;
            2 *=> frequency;
        }
        return sum / total;
    }

    // Noise internals (the fade curve, corner gradients, and blending)
    fun static float fade(float t) { return t * t * t * (t * (t * 6 - 15) + 10); }
    fun static float mix(float t, float a, float b) { return a + t * (b - a); }
    fun static float grad(int hash, float x, float y, float z) {
        hash & 15 => int h;
        h < 8 ? x : y => float u;
        h < 4 ? y : ((h == 12 || h == 14) ? x : z) => float v;
        return ((h & 1) == 0 ? u : -u) + ((h & 2) == 0 ? v : -v);
    }

    // --------------------------------
    // Vectors
    // --------------------------------

    // Reflect a vector off a surface (e.g. bouncing a velocity off a collision normal)
    fun static vec3 reflect(vec3 v, vec3 normal) {
        normal => vec3 n;
        if (n.magnitude() > 0) n.normalize();
        return v - n * (2 * v.dot(n));
    }
    fun static vec2 reflect(vec2 v, vec2 normal) {
        reflect(@(v.x, v.y, 0), @(normal.x, normal.y, 0)) => vec3 r;
        return @(r.x, r.y);
    }

    // --------------------------------
    // Angles
    // --------------------------------

    // Return the angle of a vector (in radians, counterclockwise from +x)
    fun static float angle(vec2 v) { return Math.atan2(v.y, v.x); }

    // Return a unit vector at an angle
    fun static vec2 fromAngle(float radians) { return @(Math.cos(radians), Math.sin(radians)); }

    // Rotate a vector by an angle (counterclockwise)
    fun static vec2 rotate(vec2 v, float radians) {
        Math.cos(radians) => float c;
        Math.sin(radians) => float s;
        return @(v.x * c - v.y * s, v.x * s + v.y * c);
    }

    // Rotate a matrix by an angle (counterclockwise)
    fun static float[][] rotate(float m[][], float radians) {
        Math.cos(radians) => float c;
        Math.sin(radians) => float s;
        float result[m[0].size()][m.size()];
        for (0 => int i; i < m.size(); i++) {
            for (0 => int j; j < m[0].size(); j++) {
                (m[i][j] * c - m[i][j] * s) $ float => result[j][i];
                (m[i][j] * s + m[i][j] * c) $ float => result[j][i];
            }
        }
        return result;
    }

    // Return the shortest signed difference between two angles (e.g. 350 to 10 degrees is +20)
    fun static float deltaAngle(float from, float to) {
        Math.fmod(to - from + Math.PI, 2 * Math.PI) => float d;
        if (d < 0) 2 * Math.PI +=> d;
        return d - Math.PI;
    }

    // --------------------------------
    // Vectors
    // --------------------------------

    // Get the dot product of two vectors
    fun static float dot(vec2 a, vec2 b) { return a.x * b.x + a.y * b.y; }
    fun static float dot(vec3 a, vec3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }

    // Get the cross product of two vectors
    fun static float cross(vec2 a, vec2 b) { return a.x * b.y - a.y * b.x; }
    fun static vec3 cross(vec3 a, vec3 b) { return @(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }

    // Project a vector onto another vector
    fun static vec2 proj(vec2 a, vec2 b) { return b * (dot(a, b) / dot(b, b)); }
    fun static vec3 proj(vec3 a, vec3 b) { return b * (dot(a, b) / dot(b, b)); }
}
