# Hello, Neural Network

A game where you play a neural network being trained. You hear two notes and assign probabilities to every possible next note (49 pitches × 5 volumes); after each batch the game shows your loss and the gradient of your strategy, telling you which input notes to follow more or less. Then you are tested on notes you have never seen, and a verdict asks what could be improved.

Everything in the game — sound, graphics, game logic — is written in [ChucK](https://chuck.stanford.edu/) with [ChuGL](https://chuck.stanford.edu/chugl/) and [Chodash](https://ccrma.stanford.edu/~brendan/chodash/), and it runs in the browser through [WebChuGL](https://ccrma.stanford.edu/~hoangben/webchugl/).

**Play it:** https://ccrma.stanford.edu/~taotaohe/hello-neural-network/

## Running it

### In a browser

The game needs a browser with WebGPU: Chrome or Edge (desktop or Android), or Safari 26 on iPhone, iPad and Mac. Serve the repository folder over HTTP and open the `deploy/` page:

```bash
python3 -m http.server 8000
```

Then open http://localhost:8000/deploy/. The page reloads itself once the first time, to start its service worker.

### Natively

With [ChucK](https://chuck.stanford.edu/release/) 1.5.5 or later (ChuGL is included on macOS and Windows):

```bash
chuck src/main.ck
```

Native ChucK cannot read MP3, so the theme song needs a WAV copy next to it. On macOS:

```bash
afconvert -f WAVE -d LEI16 src/song.mp3 src/song.wav
```

Without it the song button reads SONG UNAVAILABLE. Native runs have no text box, so the player is named PLAYER.

## Putting it on a website

The page loads the game from the folder named by `SRC` in `deploy/index.html` (`../src/` here). To host it, put `index.html` and `sw.js` in a folder together with the game files, set `SRC` to match (for example `src/`), and upload the folder. It must be served over https; the service worker in `sw.js` adds the cross-origin isolation headers WebChuGL needs, so no server configuration is required.

## How it is organized

| File | What it does |
| --- | --- |
| `src/main.ck` | Window, screen order, the game flow, and the text-box bridge |
| `src/entrance.ck` | Title screen, network drawing, song toggle |
| `src/name.ck` | Name screen |
| `src/instructions.ck` | Instruction and strategy slides |
| `src/stage.ck` | Training Stage / Testing Stage titles |
| `src/gameplay.ck` | The main screen: notes, keyboard, volume, probability, Record |
| `src/dataset.ck` | How input notes and target notes are generated |
| `src/distribution.ck` | The player's probabilities over the 245 outputs |
| `src/loss.ck` | Loss, gradient of the player's strategy, the loss page and its sound |
| `src/verdict.ck` | Verdict and leaderboard |
| `src/confirm.ck` | Pop-up dialogs |
| `src/help.ck` | CHAT and LOSS FUNCTION panels and their explanations |
| `src/audio.ck` | Tone, reverb and delay, note playback, Record (PitchTrack), the song |
| `src/scope.ck` | Waveform and spectrum display, adapted from sndpeek.ck |
| `src/controls.ck`, `src/ui.ck` | Buttons, keyboard, slider, drawing helpers |
| `src/typing.ck` | Asking the player for text |
| `src/chodash/` | A copy of Chodash (see below) |
| `deploy/index.html`, `deploy/sw.js` | The web page that runs the game, and its service worker |

The dataset rules, loss and gradient are documented in comments at the top of `dataset.ck` and `loss.ck`, and in the game's LOSS FUNCTION panel.

## Credits

- **ChucK, ChuGL, WebChuGL:** the ChucK team (Ge Wang, Andrew Zhu Aday, Ben Hoang, and many others).
- **Chodash** by Brendan: https://ccrma.stanford.edu/~brendan/chodash/ — included unmodified in `src/chodash/` so the game runs out of the box. It is not covered by this repository's license; see `src/chodash/NOTICE.md`.
- **PitchTrack** ChugIn (by @jwmatthys, after [helmholtz~] by Katja), loaded on the web from the WebChuGL chugin host.
- **sndpeek.ck** by Ge Wang, Andrew Zhu Aday and Kunwoo Kim, adapted in `src/scope.ck`.
- **Theme song** (`src/song.mp3`) generated with Suno v6-mini. It is not covered by this repository's license.
- Made for Stanford's Music 220A. Built with extensive assistance from Claude (Opus 5.5).

## License

The game's code is released under the [MIT License](LICENSE). Chodash and the theme song are not covered by it (see Credits).
