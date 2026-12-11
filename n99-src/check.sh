#!/bin/sh
# compile the built script the way the executor does (-O0: 200 local registers per function)
out=$(/home/claude/tools/luau-compile --binary -O0 /home/claude/scripts/NinetyNineNights 2>&1 | head -c 600 | strings | grep -i "CompileError\|SyntaxError")
if [ -n "$out" ]; then echo "COMPILE FAILED: $out"; exit 1; fi
echo "compiles at -O0"
