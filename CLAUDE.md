# Working in this repository

- At the end of every task, commit the work and rebuild the app: `./scripts/make-app.sh` (builds
  `dist/Train to Zone.app`). Do both without asking. One commit per finished task. Never push
  unless asked.
- To-dos live in `TODO.md`. Items keep their number; a finished one moves under "Done" with a note
  of what was built.
- `swift build -c release` builds everything; `.build/release/simcheck` is the headless test
  harness (`simcheck all`, `simcheck story`, `simcheck <scenario> "" <seed> <minutes> --party WAR,CLR,...`).
