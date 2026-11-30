@import "audio.ck"

// --------------------------------
// Output Distribution (49 pitches x 5 volumes)
// --------------------------------

// Probabilities the player sets stay put; what is left of 1 is shared by the untouched outputs
public class Distribution {
    (Notes.HIGH - Notes.LOW + 1) * Notes.LEVELS => int size;
    float chosen[size];
    int isSet[size];

    fun static int index(int midi, int level) { return (midi - Notes.LOW) * Notes.LEVELS + level - 1; }

    fun void reset() {
        for (0 => int i; i < size; i++) { 0 => chosen[i]; false => isSet[i]; }
    }

    // Sum of the probabilities the player has set
    fun float setTotal() {
        0 => float total;
        for (0 => int i; i < size; i++) if (isSet[i]) chosen[i] +=> total;
        return total;
    }

    fun int untouched() {
        0 => int count;
        for (0 => int i; i < size; i++) if (!isSet[i]) count++;
        return count;
    }

    // Probability of one output
    fun float at(int i) {
        if (isSet[i]) return chosen[i];
        untouched() => int count;
        return count > 0 ? Math.max(0, 1 - setTotal()) / count : 0.0;
    }

    // Largest probability an output can take without the set ones passing 1
    fun float limitFor(int i) {
        setTotal() - (isSet[i] ? chosen[i] : 0.0) => float others;
        return Math.max(0, 1 - others);
    }

    fun void assign(int i, float probability) {
        Math.clampf(probability, 0, limitFor(i)) => chosen[i];
        true => isSet[i];
    }

    // Probability of every output, in index order
    fun void values(float out[]) {
        setTotal() => float total;
        untouched() => int count;
        count > 0 ? Math.max(0, 1 - total) / count : 0.0 => float share;
        for (0 => int i; i < size; i++) (isSet[i] ? chosen[i] : share) => out[i];
    }

    // Probability of each pitch over all volumes, lowest key first
    fun void perKey(float out[]) {
        setTotal() => float total;
        untouched() => int count;
        count > 0 ? Math.max(0, 1 - total) / count : 0.0 => float share;
        for (0 => int k; k < out.size(); k++) {
            0 => out[k];
            for (0 => int l; l < Notes.LEVELS; l++) {
                k * Notes.LEVELS + l => int i;
                (isSet[i] ? chosen[i] : share) +=> out[k];
            }
        }
    }
}
