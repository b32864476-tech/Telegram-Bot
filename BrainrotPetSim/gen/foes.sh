S=/private/tmp/claude-501/s/962044499055/scratchpad; cd $S/bl/gen; export PYLIB=$S/bl/lib; BL=/Volumes/Blender/Blender.app/Contents/MacOS/Blender; O=$1; shift
[ -z "$NOB" ] && $BL -b --python foes_hd.py -- $S/bl/foes $S/bl/foes_old "$@" 2>&1 | grep "FOE\|FAIL\|Error\|line"
for y in 0.6 2.6; do $BL -b --python showf.py -- $S/bl/out/${O}_$y.png $y $S/bl/foes_old/,$S/bl/foes/ "$@" 2>&1 | grep -i error & done; wait
