#!/bin/bash
# run.sh <seconds> <godot args...> : run Godot, stop at the first script error
t=$1; shift; L=$(mktemp)
timeout -k 2 $t ${GODOT_BIN:-godot} "$@" >$L 2>&1 & p=$!
while kill -0 $p 2>/dev/null; do grep -qE "SCRIPT ERROR|Parse Error" $L && { sleep 1; pkill -P $p 2>/dev/null; kill $p 2>/dev/null; break; }; sleep 0.3; done
grep -vE "^$|ALSA|output_device|audio_driver|audio drivers|audio_server|V-Sync|set_use_vsync|ERR_CANT_OPEN|shader cache|RasterizerGLES3|Godot Engine v|OpenGL API" $L | head -${LINES_MAX:-25}; rm $L
