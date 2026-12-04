# Working in this repository

- At the end of every task, commit the work and rebuild the app: `./scripts/make-app.sh` (builds
  `dist/Counted.app`). Do both without asking. One commit per finished task. Never push
  unless asked.
- To-dos live in `TODO.md`. Items keep their number; a finished one moves under "Done" with a note
  of what was built.
- When a task is finished and committed, ask Barry (AskUserQuestion) whether he wants a spoken
  explainer of it; never play one unasked. On a yes, run `scripts/say.py "..."` (a Gemini voice;
  needs `GEMINI_API_KEY`): two to four plain spoken sentences — what changed and anything he
  should try or decide — with no file paths, code or markdown. It is in addition to the written
  answer, not instead of it. Do not play it aloud: run the script with `--no-play`, then open the
  recording in a player (`open -a "QuickTime Player" ~/Library/Caches/eqlite-say/last.wav`) so
  Barry can start it when he is ready.
- `swift build -c release` builds everything; `.build/release/simcheck` is the headless test
  harness (`simcheck all`, `simcheck story`, `simcheck <scenario> "" <seed> <minutes> --party WAR,CLR,...`).
- When the work reaches a pause point (a task just committed, or only a long background job left to
  wait on) and the conversation has grown long, say that it is a good time to run `/compact` and
  give the text to feed it, unasked: what is finished, what is still running or uncommitted, what
  to do next, and any decisions of Barry's that are not yet written down in the repository.
- When there are questions for Barry, ask them with the AskUserQuestion tool, not as prose at the
  end of a message.

## Keeping the cost down

The main session runs on the most capable model, and every turn pays again for everything already
in the conversation. Spend that model where it makes the game better, and hand the rest down.

- **Keep for the main model:** game design and balance, the writing (story, dialogue, songs, voice
  lines), how the code is laid out, bugs that have resisted a first try, and checking what a
  subagent reports before it is called done.
- **Hand to a subagent on a cheaper model** (Agent tool with `model: "sonnet"`, or `"haiku"` for
  plain lookups), with a brief that names the files and what done looks like:
  - finding things in the code or in `TODO.md`, and reading long logs (builds, GitHub runs);
  - build-and-test loops: build, run `simcheck` or `godot-check.sh`, take the game's pictures, and
    report in words what they show, sending back only a picture that shows a fault;
  - mechanical edits whose design is already decided (the same change across many files, wiring a
    key, moving a to-do under "Done");
  - balance measurements: many `simcheck` runs boiled down to a small table.
- **Keep the conversation small:**
  - do not read a large file whole (`TODO.md`, the big Swift files): search, then read the lines
    needed;
  - cut command output down (`| tail`, `grep`) and never print a whole build log;
  - prefer a check that answers in text (`simcheck`, `godot-check.sh`) to a picture; when a picture
    is needed, take one, not one after each change;
  - wait for long jobs in the background and do not poll them;
  - offer `/compact` at each committed task once the conversation is long, and say so when the
    next request is unrelated work that would be cheaper in a new session.
- A change to documents only (`TODO.md`, `CLAUDE.md`, notes) is committed without rebuilding the
  app.
