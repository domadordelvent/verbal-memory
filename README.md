# Memòria verbal

A verbal sequence memory game built with **Godot 4.7.2** and **GDScript**. Memorize a series of Catalan words and recall them in order among distractors. Use the game to practise verbal memory, sequential memory, attention, and concentration.

## Screenshots

![The recall phase showing the shuffled words and distractors.](screenshots/gameplay-01.png)

*The recall phase showing the shuffled words and distractors.*

![Feedback after recalling a full sequence in order.](screenshots/gameplay-02.png)

*Feedback after recalling a full sequence in order.*

## Video demonstration

[Watch the Verbal Memory gameplay demonstration on YouTube.](https://youtu.be/v3jqCCMcEZs)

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

In a standalone Web export, use **Baixa l’últim resultat** (Download the latest result) after restarting or changing difficulty. When the game is hosted through Cognitive Games Web, completed sessions appear in **Results**, where the site offers JSON export.

## Catalan language support

The game interface, instructions, vocabulary, and feedback are in Catalan. The bundled DejaVu Sans font and UTF-8 data preserve accented letters, the diaeresis, the cedilla, and the geminated L (`l·l`). The font license is included in `fonts/LICENSE.txt`.

## Clinical disclaimer

This game is intended for cognitive practice. It is not a validated clinical assessment tool and should not be used for diagnosis or clinical decision-making.

## Odoo Integration

Play inside [Cognitive Games for Odoo 18 Community](https://github.com/domadordelvent/odoo-cognitive-games) from **Cognitive Games → Play**. Completed sessions sync to the signed-in account and appear in **Results** and **Statistics**.

![Game running inside Cognitive Games Play](screenshots/odoo/play.png)

*Play shows the original game running inside Odoo 18 Community.*

![Odoo Results showing fictional game sessions](screenshots/odoo/results.png)

*Results lists fictional sessions and the metrics recorded by the game.*

![Odoo Statistics showing score and average accuracy over time](screenshots/odoo/statistics.png)

*Statistics shows the native charts for score and average accuracy side by side.*

## License

The project code is licensed under the [MIT License](LICENSE). The bundled DejaVu Sans font is distributed under its [third-party license](fonts/LICENSE.txt).
