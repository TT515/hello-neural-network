@import "ui.ck"

// --------------------------------
// Acknowledgements Scene
// --------------------------------

// Opened from the entrance; BACK returns there
public class AcknowledgementsScene extends StackScene {
    GText title;
    GText body;
    SketchButton back("BACK", @(2.0, 0.6)) --> root;

    fun @construct() {
        super.init("acknowledgements");

        Sketch.text("ACKNOWLEDGEMENTS", 0.4) @=> title;
        title --> root;
        title.pos(@(0, 2.75, 0));

        Sketch.text("Thanks to the Stanford 220A Teaching Team --- Chris, Soohyun, Walker, & Ching-wen --- for supervising this project, and teaching me the fundamentals used to build it. Thanks to Hongchan for introducing to me a workflow for creating the project with AI. Thanks to Ge, Andrew, Brendan, Ben, Kunwoo, and the entire ChucK Development Team for creating the building blocks to the project: ChucK, ChuGL, Chodash, WebChuGL, PitchTrack ChugIn, & sndpeek.ck.\n\nThe project was created with extensive assistance from Claude's Opus 5.5 model, Medium effort. The theme song was generated with Suno v6-mini. The author understands controversy surrounding use of frontier AI models for creative purposes, especially regarding the dubious nature of how these models were trained. This game is meant to help more people understand how neural networks are trained, and the author hopes that this understanding leads us to more sophisticated ways of perceiving, interacting with, and coexisting with AI & AI-generated content.\n\nTao-Tao He", 0.18) @=> body;
        body --> root;
        body.maxWidth(9.6);
        body.align(0);
        body.controlPoints(@(0.5, 1));
        body.pos(@(0, 2.3, 0));

        back.pos(@(0, -2.75, 0));
        back.inScope("acknowledgements");
        back.onClick(new StackPopCommand);
    }
}
