# tools

- `luau-compile`: Luau compiler (Linux x86-64). Pre-deploy check: `tools/luau-compile --binary -O0 <file> > /dev/null` must print nothing and exit 0.
- Globals check: `bash ss-src/check_globals.sh <file>` (only `fireclickdetector` / `getthreadidentity` may remain).

Run `chmod +x tools/luau-compile` after a fresh clone if it is not executable.
