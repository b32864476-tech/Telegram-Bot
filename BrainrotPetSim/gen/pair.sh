# pairs: old above, improved below. pair.sh name pets...
S=/private/tmp/claude-501/s/962044499055/scratchpad; cd $S/bl/gen; export PYLIB=$S/bl/lib; BL=/Volumes/Blender/Blender.app/Contents/MacOS/Blender; O=$1; shift; N=$S/bl/game/assets/Pets/
if [ -z "$NOB" ]; then printf '%s\n' "$@" | xargs -P 4 -n 1 sh -c "$BL -b --python plates.py -- \$0 2>&1 | grep 'HD\|FAIL\|Error\|line' | tail -4"; fi
$BL -b --python show2.py -- $S/bl/out/${O}.png 0.6 $S/bl/old/,$N "$@" 2>&1 | grep -i error | tail -3 &
$BL -b --python show2.py -- $S/bl/out/${O}b.png 2.6 $N "$@" 2>&1 | grep -i error | tail -3 & wait
