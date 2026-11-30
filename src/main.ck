@import "ui.ck"
@import "entrance.ck"
@import "instructions.ck"
@import "stage.ck"
@import "gameplay.ck"
@import "loss.ck"
@import "verdict.ck"
@import "confirm.ck"
@import "credits.ck"
@import "name.ck"
@import "help.ck"
@import "typing.ck"

// --------------------------------
// Window and Camera
// --------------------------------

GWindow.title("Hello, Neural Network");
GG.scene().backgroundColor(Ink.paper());
GG.camera().orthographic();
GG.camera().posZ(10);
GG.outputPass().tonemap(OutputPass.ToneMap_None);

// Keep the whole 11 x 6.5 layout visible at any window shape
fun void fitView() {
    GWindow.framebufferSize() => vec2 size;
    if (size.y <= 0) return;
    GG.camera().viewSize(Math.max(6.5, 11.0 / (size.x / size.y)));
}

// --------------------------------
// Typing (the web page shows a text box; native runs have none, so they answer PLAYER)
// --------------------------------

global string typePrompt;
global string typedText;
global Event typeRequest;
global Event typed;
Typing typing;

// The page leaves a "web" file for the game to find
FileIO probe;
probe.open(me.dir() + "web", FileIO.READ) => int isWeb;
probe.close();

fun void answerTyping() {
    while (true) {
        typing.request => now;
        if (isWeb) {
            typing.prompt => typePrompt;
            typeRequest.broadcast();
            typed => now;
            typedText => typing.answer;
        }
        else "PLAYER" => typing.answer;
        typing.done.broadcast();
    }
}
spork ~ answerTyping();

// --------------------------------
// Screens
// --------------------------------

// Entrance -> Name -> Instructions -> Strategy -> Training Stage -> Training (loss after each batch)
// -> Testing Stage -> Testing (loss after the run) -> Verdict (each answer explains, and may retry)
EntranceScene entrance;
NameScene nameScreen(typing);
InstructionsScene instructions("instructions", "YOU ARE A NEURAL NETWORK. WE ARE TRAINING YOU TO CONTINUE A MUSIC PASSAGE. ASSIGN PROBABILITIES TO EACH OF THE POSSIBLE CONTINUATIONS BASED ON THE GIVEN NOTES.");
InstructionsScene strategy("strategy", "DEVELOP A STRATEGY TO PREDICT THE NEXT PITCH & VOLUME BASED ON THE PITCHES YOU ARE GIVEN. ADAPT THE STRATEGY BASED ON FEEDBACK GIVEN AFTER THE COMPLETION OF EACH BATCH.");
StageScene trainingStage("training-stage", "TRAINING\nSTAGE");
StageScene testingStage("testing-stage", "TESTING\nSTAGE");
GameplayScene gameplay;
LossScene lossPage;
VerdictScene verdict;
DialogScene dialog("dialog");
AcknowledgementsScene credits;
InfoScene lossInfo("loss-function", "THE LOSS FUNCTION");
ChatScene chat(typing);
lossInfo.show(Explanations.lossFunction());

// One song for the entrance and verdict screens; example passages play while it is off
Song song;
song.load(me.dir() + "song.wav");
Examples examples;
entrance.useSong(song, examples);
verdict.useSong(song, examples);

entrance.acknowledgements.onClick(new StackPushCommand(credits));
entrance.start.onClick(new StackReplaceCommand(nameScreen));
nameScreen.next.onClick(new StackReplaceCommand(instructions));
instructions.next.onClick(new StackReplaceCommand(strategy));
strategy.next.onClick(new StackReplaceCommand(trainingStage));
trainingStage.then(gameplay);
testingStage.then(gameplay);
gameplay.begin("TRAINING", 2);

// The name typed on the name screen labels this player's results
fun void takeNames() {
    while (true) {
        nameScreen.next.clicked => now;
        nameScreen.playerName => gameplay.player;
    }
}
spork ~ takeNames();

fun void train(int batches) {
    gameplay.begin("TRAINING", batches);
    Stack.replace(trainingStage);
}

fun void test() {
    gameplay.begin("TESTING", 1);
    Stack.replace(testingStage);
}

// A fresh model for the next player, starting from the name screen
fun void nextPlayer() {
    gameplay.newModel();
    gameplay.begin("TRAINING", 2);
    nameScreen.reset();
}

// Show the loss after each batch, then go on to the next batch, phase, or verdict
fun void flow() {
    while (true) {
        gameplay.batchDone => now;
        lossPage.show(gameplay.lastLoss, gameplay.lastGradient, gameplay.lastLabel);
        Stack.replace(lossPage);
        lossPage.next.clicked => now;

        if (gameplay.batch <= gameplay.batches) Stack.replace(gameplay);
        else if (gameplay.phase == "TRAINING") test();
        else {
            verdict.show(gameplay.player, gameplay.lastLoss.total());
            Stack.replace(verdict);
            decide();
        }
    }
}

// Pop up a message; returns true if the action button was chosen
fun int ask(string text, string actionLabel) {
    dialog.set(text, "BACK", actionLabel);
    Stack.push(dialog);
    dialog.chosen => now;
    Stack.pop();
    return dialog.confirmed;
}

// Each verdict answer explains itself; some offer a way to try again
fun void decide() {
    while (true) {
        verdict.chosen => now;
        verdict.choice => int choice;
        if (choice == VerdictScene.OUT_OF_DISTRIBUTION) {
            ask("No such thing exists as a test set out of distribution. This only infers that the training set's distribution doesn't represent the true distribution that the model is asked to predict notes from. The reason for this can be the training set is too small, or the training set is biased.", "");
        }
        else if (choice == VerdictScene.TOO_SMALL) {
            if (ask("Without enough training data, even a neural network as powerful as YOU cannot find patterns that are key to predicting the correct note. Do you want to re-train yourself with a larger training set?", "YES")) {
                gameplay.larger++;
                train(5 * gameplay.larger);
                return;
            }
        }
        else if (choice == VerdictScene.HYPERPARAMS) {
            if (ask("The key hyperparameter is the learning rate, which YOU control: it depends on how you react to the feedback during training. Consider adjusting yourself.", "TRY AGAIN")) {
                train(2);
                return;
            }
        }
        else {
            if (ask("So you are saying if we pick another fresh-new neural network and train it, we can have better results. Fine...pick another friend and see if you do better!", "CONTINUE")) {
                nextPlayer();
                Stack.replace(nameScreen);
                return;
            }
        }
    }
}
spork ~ flow();

// Exit during gameplay: confirm, then go back to the entrance for the next player (the leaderboard stays)
fun void exits() {
    while (true) {
        gameplay.exitRequested => now;
        dialog.set("EXIT THE GAME? THIS PLAYER'S PROGRESS WILL BE LOST.", "KEEP PLAYING", "YES, EXIT");
        Stack.push(dialog);
        dialog.chosen => now;
        if (!dialog.confirmed) { Stack.pop(); continue; }
        Stack.clear();
        nextPlayer();
        Stack.push(entrance);
    }
}
spork ~ exits();

// --------------------------------
// Corner: CHAT and LOSS FUNCTION on every screen
// --------------------------------

Corner corner --> GG.scene();

// The screen a panel is about: the top one, or the one under a pop-up
fun string currentScreen() {
    for (Stack.size() - 1 => int i; i >= 0; i--) {
        Stack.stack[i] @=> StackScene scene;
        if (scene == chat || scene == lossInfo || scene.isTransparent) continue;
        return scene.name;
    }
    return "";
}

// Open a panel, or close it if it is already open (only one panel at a time)
fun void toggle(StackScene panel) {
    Stack.top() @=> StackScene top;
    if (top == panel) { Stack.pop(); return; }
    if (top == chat || top == lossInfo) Stack.pop();
    if (panel == chat) chat.about(currentScreen());
    Stack.push(panel);
}

Stack.push(entrance);

// Main loop
while (true) {
    GG.nextFrame() => now;
    fitView();
    corner.place();
    Button.update();
    if (corner.chatPick.take()) toggle(chat);
    if (corner.lossPick.take()) toggle(lossInfo);
    Stack.update();
}
