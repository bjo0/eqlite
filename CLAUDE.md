# Working in this repository

- At the end of every task, commit the work and rebuild the app: `./scripts/make-app.sh` (builds
  `dist/Train to Zone.app`). Do both without asking. One commit per finished task. Never push
  unless asked.
- To-dos live in `TODO.md`. Items keep their number; a finished one moves under "Done" with a note
  of what was built.
- `swift build -c release` builds everything; `.build/release/simcheck` is the headless test
  harness (`simcheck all`, `simcheck story`, `simcheck <scenario> "" <seed> <minutes> --party WAR,CLR,...`).
- When the work reaches a pause point (a task just committed, or only a long background job left to
  wait on) and the conversation has grown long, say that it is a good time to run `/compact` and
  give the text to feed it, unasked: what is finished, what is still running or uncommitted, what
  to do next, and any decisions of Barry's that are not yet written down in the repository.
- When there are questions for Barry, ask them with the AskUserQuestion tool, not as prose at the
  end of a message.
