S=/private/tmp/claude-501/s/962044499055/scratchpad; cd $S/bl/gen; export PYLIB=$S/bl/lib
xargs -P 2 -n 7 /Volumes/Blender/Blender.app/Contents/MacOS/Blender -b --python plates.py -- 2>&1 | grep 'HD\|FAIL\|Error\|line'
