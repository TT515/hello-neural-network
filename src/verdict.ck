@import "ui.ck"
@import "controls.ck"
@import "loss.ck"

// --------------------------------
// Verdict Scene
// --------------------------------

// Pass or fail, the player is asked how to improve the model; each answer is a way to try again
public class VerdictScene extends StackScene {
    0.3 => float THRESHOLD;

    // Choices, in the order of the answers
    0 => static int OUT_OF_DISTRIBUTION;
    1 => static int TOO_SMALL;
    2 => static int HYPERPARAMS;
    3 => static int UNLUCKY;
    int choice;
    Event chosen;
    Pick pick;

    // Leaderboard: one row per test run (a trial), numbered per player
    5 => int ROWS;
    string players[0];
    int trials[0];
    float losses[0];

    GText message;
    GText scoreText;
    GText boardText;
    int passed;
    SongToggle @ songToggle;

    fun @construct() {
        super.init("verdict");

        Sketch.box(@(5.0, 2.6), 0.04, Ink.pen()) @=> GLines messageBox;
        messageBox --> root;
        messageBox.pos(@(-2.75, 1.35, 0));
        Sketch.text("", 0.27) @=> message;
        message --> root;
        message.maxWidth(4.4);
        message.align(0);
        message.pos(@(-2.75, 1.35, 0.01));

        Sketch.text("", 0.2) @=> scoreText;
        scoreText --> root;
        scoreText.controlPoints(@(0, 0.5));
        scoreText.pos(@(-5.2, -0.3, 0));

        Sketch.text("", 0.18) @=> boardText;
        boardText --> root;
        boardText.controlPoints(@(0, 1));
        boardText.pos(@(-5.2, -0.75, 0));

        // Four answers on the right
        ["TEST SET OUT OF DISTRIBUTION", "TRAINING SET TOO SMALL (OVERFIT)", "HYPERPARAMS", "UNLUCKY INITIALIZATION"] @=> string answers[];
        for (0 => int i; i < answers.size(); i++) {
            SketchButton answer(answers[i], @(5.0, 0.7)) --> root;
            answer.label.size(0.2);
            answer.pos(@(2.75, 0.75 - i * 0.95, 0));
            answer.inScope("verdict");
            answer.onClick(new PickCommand(pick, i));
        }
    }

    // Add the song toggle (the song is shared with other screens)
    fun void useSong(Song song, Examples examples) {
        new SongToggle(song, examples, "verdict") @=> songToggle;
        songToggle --> root;
        songToggle.pos(@(-3.9, -2.75, 0));
        songToggle.note --> root;
    }

    fun void exit() { if (songToggle != null) songToggle.leave(); }

    // Record a test run and show the matching verdict (before showing the scene)
    fun void show(string player, float testLoss) {
        1 => int trial;
        for (string earlier : players) if (earlier == player) trial++;
        players << player;
        trials << trial;
        losses << testLoss;

        testLoss < THRESHOLD => passed;
        if (passed) message.text("YOU MINIMIZED THE LOSS! WE WILL DEPLOY YOU IN OUR NEXT MUSIC GEN MODEL. HOW COULD YOU IMPROVE IT FURTHER?");
        else message.text("YOU DIDN'T MINIMIZE THE LOSS. WHY DO YOU THINK YOU FAILED?");
        scoreText.text(player + " - TRIAL " + trial + "  TEST LOSS " + Std.ftoa(testLoss, 3) + "  (NEEDED UNDER " + Std.ftoa(THRESHOLD, 1) + ")");

        // The lowest test losses so far, best first
        int order[losses.size()];
        for (0 => int i; i < order.size(); i++) i => order[i];
        for (1 => int i; i < order.size(); i++) {
            for (i => int j; j > 0 && losses[order[j]] < losses[order[j - 1]]; j--) {
                order[j] => int swap;
                order[j - 1] => order[j];
                swap => order[j - 1];
            }
        }
        "LEADERBOARD (LOWEST TEST LOSS)" => string board;
        for (0 => int k; k < Math.min(ROWS, order.size()); k++) {
            order[k] => int i;
            "\n  " + (k + 1) + ". " + players[i] + " - TRIAL " + trials[i] + "   " + Std.ftoa(losses[i], 3)
                + (losses[i] < THRESHOLD ? "   DEPLOYED" : "") +=> board;
        }
        boardText.text(board);
    }

    fun void update() {
        if (songToggle != null) songToggle.track();
        if (!pick.take()) return;
        pick.value => choice;
        chosen.broadcast();
    }
}
