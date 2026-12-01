#!/bin/bash
# usage: runq.sh <label> <engine> <matches> <seed> <bot> [knobs...]
label=$1; shift; e=$1; m=$2; seed=$3; bot=$4; shift 4
/home/claude/tools/luau -O2 --codegen sim.luau -a $e $m $seed $bot ${LEARNMODE:-learn} 0 0.25 "$@" > q_$label.txt 2>&1
