# Twenty One simulator

`luau -O2 --codegen sim.luau -a <engine> <matches> <seed> <bot> [learn|nolearn|tightlearn] [threat] [share] [knob=value ...]`

- `<engine>`: a file in `engines/` (copy any `t21_engine.lua` there as `<name>.luau`; `git show <commit>:t21-src/t21_engine.lua` for an old build). `engines/knobs.luau` is t21-9 with test knobs (`Engine.TUNE`, `Engine.THREAT`).
- `<bot>`: `g` (the opponent of the logs: draws by room to the target, uses trump cards the way he did), `keen` (uses them 1.6x as readily), `tight`, `sharp`, `notrump`, `nofix`, `nohit`, `noattack`, `nobets`.
- The engine is player 1 and always moves first, as in the real game. Prints matches won, rounds, lives per round, bust rates and how the engine's last stated chance came true.
- `parse.py` turns `TwentyOne/log.txt` into `rounds.json`; `an2.py`..`an4.py` are the checks run on it (results by build, calibration, the opponent's moves).
- 700 matches is about 6 minutes on one core; the standard error on matches won is then about 1.7 points.
