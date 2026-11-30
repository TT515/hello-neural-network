@import "ui.ck"

// --------------------------------
// Sound Peek (adapted from resources/sndpeek.ck)
// --------------------------------

// Waveform on top and a spectrum waterfall below, drawn in a box
public class SoundPeek extends GGen {
    1024 => int WINDOW_SIZE;
    256 => int BINS;
    50.0 => float LOW_HZ;
    4000.0 => float HIGH_HZ;
    18 => int DEPTH;

    Gain input;
    input => Flip accum => blackhole;
    input => PoleZero dcBlock => FFT fft => blackhole;

    vec2 size;
    GLines waveform --> this;
    GLines waterfall[DEPTH];
    int playhead;

    float samples[0];
    complex response[0];
    float window[];
    vec2 wavePoints[WINDOW_SIZE];
    vec2 spectrumPoints[BINS];

    fun @construct(vec2 size) {
        size => this.size;
        0.95 => dcBlock.blockZero;
        WINDOW_SIZE => accum.size;
        Windowing.hann(WINDOW_SIZE) => fft.window;
        WINDOW_SIZE * 2 => fft.size;
        Windowing.hann(WINDOW_SIZE) @=> window;

        Sketch.box(size, 0.04, Ink.pen()) --> this;
        Sketch.text("sndpeek", 0.2) @=> GText caption;
        caption --> this;
        caption.controlPoints(@(0, 1));
        caption.pos(@(-size.x / 2 + 0.15, size.y / 2 - 0.12, 0.01));

        waveform.width(0.015);
        waveform.color(Ink.blue());
        waveform.posY(size.y / 4);
        for (GLines line : waterfall) {
            line --> this;
            line.width(0.01);
        }
        spork ~ analyze();
    }

    // Feed a sound into the display
    fun void watch(UGen source) { source => input; }

    // Keep the latest waveform window and spectrum
    fun void analyze() {
        while (true) {
            accum.upchuck();
            accum.output(samples);
            fft.upchuck();
            fft.spectrum(response);
            WINDOW_SIZE::samp / 2 => now;
        }
    }

    // Redraw from the latest analysis (call every frame)
    fun void update() {
        if (samples.size() != WINDOW_SIZE || response.size() < BINS) return;
        size.x - 0.4 => float width;

        // Waveform, tapered at the ends
        for (0 => int i; i < WINDOW_SIZE; i++) {
            -width / 2 + width * i / WINDOW_SIZE => wavePoints[i].x;
            Math.clampf(samples[i] * 3 * window[i], -size.y / 4 + 0.15, size.y / 4 - 0.15) => wavePoints[i].y;
        }
        waveform.positions(wavePoints);

        // Newest spectrum at the front on a log frequency axis, older ones stepped back and fading
        width - DEPTH * 0.04 => float front;
        (second / samp) / fft.size() => float binHz;
        for (0 => int i; i < BINS; i++) {
            LOW_HZ * Math.pow(HIGH_HZ / LOW_HZ, i $ float / (BINS - 1)) / binHz => float bin;
            Math.min(bin $ int, response.size() - 2) => int b;
            bin - b => float frac;
            (response[b] $ polar).mag * (1 - frac) + (response[b + 1] $ polar).mag * frac => float mag;
            -width / 2 + front * i / (BINS - 1) => spectrumPoints[i].x;
            Math.min(1.5, 0.9 * Math.sqrt(mag * 25)) => spectrumPoints[i].y;
        }
        spectrumPoints => waterfall[playhead].positions;
        (playhead + 1) % DEPTH => playhead;
        playhead => int line;
        for (0 => int i; i < DEPTH; i++) {
            line--; if (line < 0) DEPTH - 1 => line;
            waterfall[line].pos(@(i * 0.04, -size.y / 2 + 0.2 + i * 0.05, -i * 0.001));
            waterfall[line].color(Ink.mix(Ink.pen(), Ink.paper(), Math.pow(i $ float / DEPTH, 0.7)));
        }
    }
}
