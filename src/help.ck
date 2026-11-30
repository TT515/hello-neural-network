@import "ui.ck"
@import "controls.ck"
@import "typing.ck"

// --------------------------------
// Explanations (what each screen has to do with neural networks)
// --------------------------------

public class Explanations {

    // The explanation for a screen, by its scene name
    fun static string forScene(string name) {
        if (name == "entrance") return "This is the start of a training run. A neural network is a function with many adjustable numbers, called weights or parameters. It takes an input and produces an output, and training means adjusting the weights until the outputs match real data well. In this game YOU are the network: your judgment plays the role of the weights. Here the input is two notes, each with a pitch and a volume, and the output is a probability for every possible next note. The passages playing in the background are samples from the dataset you will be trained on: two input notes, then the note that actually followed.";
        if (name == "name") return "Every player in this game is a separate model. In practice, engineers train many models, often the same design started from different random weights, and compare them on the same test set before choosing one to deploy. The leaderboard works the same way: each test run is a trial, and a lower test loss is better. Your name only labels your model's results.";
        if (name == "instructions") return "A classification network does not give one answer. It gives a probability distribution over all the answers it could give, usually through a softmax layer so the probabilities add up to 1. Here there are 245 possible answers: 49 pitches from C2 to C6 times 5 volume levels. You will set those probabilities with the slider. Spreading probability expresses uncertainty; concentrating it expresses confidence, which only pays off when you are right.";
        if (name == "strategy") return "A network's strategy is the function its weights encode. It does not memorize single examples; it learns a rule that maps any input to an output. Here the rule is how your next note depends on the two notes you are given. The training data comes from hidden rules plus random noise, so no strategy is perfect. The feedback after each batch tells you how to change your rule, just as gradients tell a network how to change its weights.";
        if (name == "training-stage") return "In the training stage the network sees examples together with their correct answers, called labels. For each batch it measures a loss for its predictions and then updates its weights, using the average gradient over the batch. Larger batches give smoother, more reliable updates; smaller ones give noisier updates. Here each batch has 2 passages, and you see the loss and the gradient after every batch.";
        if (name == "testing-stage") return "The testing stage measures generalization: how well the trained network does on examples it has never seen. No weights change during testing and there is no feedback until the end. A network can do well in training and still fail the test if it overfit, learning quirks of its training examples instead of the underlying pattern.";
        if (name == "gameplay") return "Each passage is one example: the input is two notes and the label is the note that followed. Your probability settings are the network's output layer. In training, the target is revealed after you submit, and the loss counts how much probability you put far from it. In testing, the targets stay hidden and the weights are frozen, so the test shows what you actually learned. RECORD works like a sensor: it detects the pitch and volume you sing or play and selects that output, just as clicking would.";
        if (name == "loss") return "This screen is the backward pass. The loss total measures how wrong the batch's predictions were. The grid shows the gradient of the loss with respect to four parameters of your strategy: how strongly your output pitch follows note 1's pitch and note 2's pitch, and how strongly your output volume follows each note's volume. Gradient descent moves every parameter a small step against its gradient; the numbers shown are that step, the negative gradient. FOLLOW MORE means lean on that note more, FOLLOW LESS means lean on it less. The OVERALL lines are the bias terms: shift all your answers higher or lower, louder or quieter. How far you actually change is your learning rate.";
        if (name == "verdict") return "After testing, engineers diagnose what went wrong or what could be better. The four answers are common explanations in machine learning: a mismatch between training and test data, too little training data, badly chosen hyperparameters such as the learning rate, and an unlucky random starting point for the weights. Each points to a different fix, and not every explanation holds up.";
        if (name == "acknowledgements") return "Neural networks are built on many layers of other people's work: programming languages, libraries, datasets and decades of research. This game is the same: it stands on ChucK, ChuGL, Chodash, WebChuGL, PitchTrack and sndpeek.";
        return "This screen is part of training a neural network: you play the network, the game plays the training process.";
    }

    // The objective and how the loss is computed
    fun static string lossFunction() {
        return "OBJECTIVE: Given two notes, predict the note that comes next. You assign a probability to each of the 245 possible outputs (49 pitches from C2 to C6, times 5 volume levels). Outputs you don't set share whatever probability is left. Training tries to make the loss as small as possible.\n\n"
            + "LOSS FOR ONE PASSAGE = PITCH + VOLUME + OVERCONFIDENCE\n"
            + "PITCH = sum over outputs of p(output) x ((output pitch - target pitch) / 12)^2, the error in octaves\n"
            + "VOLUME = sum over outputs of p(output) x ((output volume - target volume) / 4)^2, the error in full volume ranges\n"
            + "OVERCONFIDENCE = e x max(0, largest probability - 0.9)\n\n"
            + "This is the expected squared error under your distribution, plus a penalty for putting more than 90% on a single answer. A batch's loss is the average over its passages. Training shows it after every batch of 2 passages; testing shows it once, after the test run. A test loss under 0.3 deploys the model.";
    }
}

// --------------------------------
// Info Scene (a panel over the current screen)
// --------------------------------

public class InfoScene extends StackScene {
    StackPanel dim(@(40, 40), Ink.pen(), 0.35) --> root;
    @(10.4, 5.6) => vec2 cardSize;
    GText title;
    GText body;
    SketchButton close("CLOSE", @(1.8, 0.55)) --> root;

    fun @construct() {}

    fun @construct(string name, string heading) { setup(name, heading); }

    // Build the panel (subclasses call this from their own constructors)
    fun void setup(string name, string heading) {
        super.init(name);
        true => isTransparent;
        root.posZ(2.5);

        GGen card --> root;
        card.pos(@(0, 0.15, 0.1));
        Sketch.fill(cardSize, Ink.paper()) --> card;
        Sketch.box(cardSize, 0.04, Ink.pen()) @=> GLines frame;
        frame --> card;
        frame.posZ(0.01);

        Sketch.text(heading, 0.32) @=> title;
        title --> root;
        title.controlPoints(@(0, 0.5));
        title.pos(@(-cardSize.x / 2 + 0.35, 0.15 + cardSize.y / 2 - 0.4, 0.2));

        Sketch.text("", 0.185) @=> body;
        body --> root;
        body.maxWidth(cardSize.x - 0.7);
        body.align(0);
        body.controlPoints(@(0, 1));
        body.pos(@(-cardSize.x / 2 + 0.35, 0.15 + cardSize.y / 2 - 0.75, 0.2));

        close.pos(@(cardSize.x / 2 - 1.25, 0.15 - cardSize.y / 2 + 0.45, 0.2));
        close.inScope(name);
        close.onClick(new StackPopCommand);
    }

    fun void show(string text) { body.text(text); }
}

// --------------------------------
// Chat Scene (explains the current screen; questions get a standard reply)
// --------------------------------

public class ChatScene extends InfoScene {
    "If you have a question, please look it up on Google, watch a YouTube tutorial, or ask a friend who is familiar with neural networks or an AI chatbot." => string REPLY;

    Typing @ typing;
    GText exchange;
    SketchButton ask("ASK A QUESTION", @(2.8, 0.55)) --> root;
    Pick askPick;

    fun @construct(Typing typing) {
        setup("chat", "CHAT");
        typing @=> this.typing;

        Sketch.text("", 0.185) @=> exchange;
        exchange --> root;
        exchange.maxWidth(cardSize.x - 0.7);
        exchange.align(0);
        exchange.controlPoints(@(0, 1));
        exchange.pos(@(-cardSize.x / 2 + 0.35, -0.75, 0.2));

        ask.pos(@(cardSize.x / 2 - 3.85, 0.15 - cardSize.y / 2 + 0.45, 0.2));
        ask.inScope("chat");
        ask.onClick(new PickCommand(askPick, 1));
    }

    // Explain a screen and clear the last exchange
    fun void about(string sceneName) {
        show(Explanations.forScene(sceneName));
        exchange.text("");
    }

    fun void askQuestion() {
        Typing.trim(typing.ask("ASK A QUESTION")) => string question;
        if (question == "") return;
        exchange.text("YOU: " + question + "\n\nCHAT: " + REPLY);
    }

    fun void update() { if (askPick.take()) spork ~ askQuestion(); }
}

// --------------------------------
// Corner (CHAT and LOSS FUNCTION, in the bottom-right corner of every screen)
// --------------------------------

public class Corner extends GGen {
    SketchButton lossButton("LOSS FUNCTION", @(2.2, 0.4)) --> this;
    SketchButton chatButton("CHAT", @(1.1, 0.4)) --> this;
    Pick lossPick;
    Pick chatPick;

    fun @construct() {
        lossButton.label.size(0.16);
        chatButton.label.size(0.16);
        lossButton.pos(@(-1.75, 0, 0));
        chatButton.onClick(new PickCommand(chatPick, 1));
        lossButton.onClick(new PickCommand(lossPick, 1));
        posZ(3);
    }

    // Keep to the bottom-right corner of whatever the window shows (call every frame)
    fun void place() {
        GWindow.framebufferSize() => vec2 size;
        if (size.y <= 0) return;
        GG.camera().viewSize() / 2 => float halfHeight;
        halfHeight * size.x / size.y => float halfWidth;
        pos(@(halfWidth - 0.7, -halfHeight + 0.3, 3));
    }
}
