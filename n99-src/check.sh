#!/bin/sh
# compile the built script the way the executor does (-O0: 200 local registers per function)
out=$(/home/claude/tools/luau-compile --binary -O0 /home/claude/scripts/NinetyNineNights 2>&1 | head -c 600 | strings | grep -i "CompileError\|SyntaxError")
if [ -n "$out" ]; then echo "COMPILE FAILED: $out"; exit 1; fi
echo "compiles at -O0"
# A patch once cut 1,100 lines out of the planner and it still compiled: compare sizes.
now=$(wc -l < deploy.lua); last=$(cat .lines 2>/dev/null || echo 0)
if [ "$last" -gt 0 ] && [ $((last - now)) -gt 150 ]; then echo "SIZE CHECK FAILED: deploy.lua $last -> $now lines"; exit 1; fi
echo "$now" > .lines; echo "size ok ($last -> $now lines)"
