@doc "TweenEase holds the easing curves (progress in, eased progress out)"
public class TweenEase {

    // --------------------------------
    // Easing Curves
    // --------------------------------

    @doc "A constant speed."
    0 => static int LINEAR;

    @doc "A curve that starts slow and speeds up (quadratic)."
    1 => static int IN_QUAD;

    @doc "A curve that starts fast and slows down (quadratic, the default)."
    2 => static int OUT_QUAD;

    @doc "A curve that starts and ends slow (quadratic)."
    3 => static int IN_OUT_QUAD;

    @doc "A curve that starts slow and speeds up (cubic)."
    4 => static int IN_CUBIC;

    @doc "A curve that starts fast and slows down (cubic)."
    5 => static int OUT_CUBIC;

    @doc "A curve that starts and ends slow (cubic)."
    6 => static int IN_OUT_CUBIC;

    @doc "A curve that starts slow and speeds up (sine, the gentlest)."
    7 => static int IN_SINE;

    @doc "A curve that starts fast and slows down (sine, the gentlest)."
    8 => static int OUT_SINE;

    @doc "A curve that starts and ends slow (sine, the gentlest)."
    9 => static int IN_OUT_SINE;

    @doc "A curve that pulls back before moving forward."
    10 => static int IN_BACK;

    @doc "A curve that overshoots the end and settles back."
    11 => static int OUT_BACK;

    @doc "A curve that overshoots and wobbles before settling, like a spring."
    12 => static int OUT_ELASTIC;

    @doc "A curve that bounces at the end, like a dropped ball."
    13 => static int OUT_BOUNCE;

    // --------------------------------
    // Easing Functions
    // --------------------------------

    @doc "Return the eased progress of a curve (0 to 1, with overshoot for back and elastic)."
    fun static float apply(int ease, float t) {
        if (ease == IN_QUAD) return t * t;
        if (ease == OUT_QUAD) return 1 - (1 - t) * (1 - t);
        if (ease == IN_OUT_QUAD) return t < 0.5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2;
        if (ease == IN_CUBIC) return t * t * t;
        if (ease == OUT_CUBIC) return 1 - Math.pow(1 - t, 3);
        if (ease == IN_OUT_CUBIC) return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
        if (ease == IN_SINE) return 1 - Math.cos(t * Math.PI / 2);
        if (ease == OUT_SINE) return Math.sin(t * Math.PI / 2);
        if (ease == IN_OUT_SINE) return -(Math.cos(Math.PI * t) - 1) / 2;
        if (ease == IN_BACK) return 2.70158 * t * t * t - 1.70158 * t * t;
        if (ease == OUT_BACK) return 1 + 2.70158 * Math.pow(t - 1, 3) + 1.70158 * Math.pow(t - 1, 2);
        if (ease == OUT_ELASTIC) {
            if (t <= 0) return 0;
            if (t >= 1) return 1;
            return Math.pow(2, -10 * t) * Math.sin((t * 10 - 0.75) * (2 * Math.PI / 3)) + 1;
        }
        if (ease == OUT_BOUNCE) return bounce(t);
        return t;
    }

    // Return the bounce curve (used by OUT_BOUNCE)
    @doc "(hidden)"
    fun static float bounce(float t) {
        7.5625 => float n;
        2.75 => float d;
        if (t < 1 / d) return n * t * t;
        if (t < 2 / d) { 1.5 / d -=> t; return n * t * t + 0.75; }
        if (t < 2.5 / d) { 2.25 / d -=> t; return n * t * t + 0.9375; }
        2.625 / d -=> t;
        return n * t * t + 0.984375;
    }
}
