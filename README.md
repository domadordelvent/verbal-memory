# Memòria verbal

**v1.0.0 · Godot 4.7.2 · GDScript · MIT**

Study a sequence of Catalan words and reconstruct it among distractors. Stacked cards and position markers distinguish study from recall.

| Start screen | Exercise |
| --- | --- |
| ![Memòria verbal start screen](screenshots/cover.png) | ![Memòria verbal exercise](screenshots/exercise.png) |

This exercise is part of a modular cognitive training platform. It runs independently and integrates with [Cognitive Games for Odoo 18](https://github.com/domadordelvent/odoo-cognitive-games). It is not a clinical diagnostic instrument. No claim of clinical efficacy is made.

## Quick start

Import `project.godot` in Godot 4.7.2 and press **F5**. For a fresh checkout from a terminal, run the following commands in the repository root.

```sh
godot --headless --editor --import
godot --path .
```

## Odoo integration

Open **Cognitive Games → Play** in [18.0.8.0.0](https://github.com/domadordelvent/odoo-cognitive-games/releases/tag/18.0.8.0.0). The bundled Web export queues completed sessions for the signed-in user. **Results** retains the original JSON and **Statistics** supports longitudinal review. Retries reuse the session ID to prevent duplicates.

![Memòria verbal running in Odoo](screenshots/odoo.png)

## How to play

1. Choose a difficulty and press **Començar** (Start).
2. Watch the words appear one at a time for **1.5 seconds per word**.
3. When the choices appear, select the original words in the same order. A wrong selection ends the round immediately.
4. Check the feedback, then play the next round when it starts automatically.

Each round earns **10 points** for a correctly recalled sequence. Play for as many rounds as you like. Use **So activat / So desactivat** to toggle sound. The game keeps the top three positive session scores locally.

## Difficulty

- **Fàcil (Easy)** — 3–4 words and two distractors.
- **Intermedi (Intermediate)** — 5–6 words and three distractors.
- **Avançat (Advanced)** — 7–9 words and four distractors.

The vocabulary contains **320 Catalan words**. Each round has distinct choices. Three consecutive correct sequences increase the length by one, up to the limit for the selected difficulty. An error resets the streak.

## Requirements

- **Godot 4.7.2 Standard** with GDScript support.
- A graphics driver that supports Godot’s GL Compatibility renderer.
- Git to clone the project, or download the ZIP from GitHub.

The game runs locally without add-ons. The Linux and Web export presets require matching Godot export templates.

## Installation and running

```sh
git clone https://github.com/domadordelvent/verbal-memory.git
cd verbal-memory
```

Import `project.godot` in the Godot Project Manager, then press **F5**. To run from a terminal with Godot on your PATH:

```sh
godot --path .
```

## Results export

**Reiniciar** (Restart), changing difficulty, or closing the desktop window normally ends the session. A session must contain at least one completed round to be exported.

Desktop results are saved as individual UTF-8 JSON files in `user://cognitive-results/verbal_memory/`. Set the `COGNITIVE_RESULTS_DIR` environment variable before launch to use a different parent directory. Each file uses the Cognitive Results format, including the game ID `verbal_memory`, a session ID, and the UTC timestamp. Both `game_id` and `timestamp_utc` are included.

The export includes round counts, accuracy, score, the longest correctly recalled sequence, mean response time, population standard deviation, session duration, difficulty, and presentation time per word. Response time runs from the first frame with the choices to the last correct selection or the first error. Response times and session duration are in milliseconds. Presentation time is in seconds.

In a standalone Web export, use **Baixa l’últim resultat** (Download the latest result) after restarting or changing difficulty.

## Catalan language support

The game interface, instructions, vocabulary, and feedback are in Catalan. The bundled DejaVu Sans font and UTF-8 data preserve accented letters, the diaeresis, the cedilla, and the geminated L (`l·l`). The font license is included in `fonts/LICENSE.txt`.

## License

The game is released under the [MIT License](LICENSE). DejaVu Sans retains its [font license](fonts/LICENSE.txt). See the [Godot license and third-party notices](https://godotengine.org/license/).
