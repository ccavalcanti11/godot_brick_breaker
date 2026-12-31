# Robot Brick Breaker

A Godot 4.8 game. The project is in `brickbreaker/`, and the current game is on the branch
`feature/first-steps`. `main` is an empty project, so start new work from `feature/first-steps`.

`GAME_RULES.md` is the source of truth for design, balance, code and workflow. Follow it in every change:

- Rules marked **Decided** can only be changed by Carlos. If a request from Carlos conflicts with one, the
  request wins: say which rule it changes, and update the rule and the decision log in the same pull request.
- Rules marked **Guideline** apply by default. Explain in the pull request when you depart from one.
- Rules marked **Proposed** wait for Carlos. Do not apply them to anything new until Carlos approves them.
- Do not build anything from "Planned, not approved" or "Decided, not scheduled" until Carlos says go.
- Values you can tune and the test commands are in `ADJUSTABLE_PARAMETERS.md`.

@GAME_RULES.md
