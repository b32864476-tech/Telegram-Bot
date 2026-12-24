S=/private/tmp/claude-501/s/962044499055/scratchpad; cd $S/bl/gen; Y=${1:-0.6}; D=${2:-$S/bl/old/,$S/bl/game/assets/Pets/}
i=0; xargs -n 10 < names.txt | while read -r l; do echo "$i $l"; i=$((i+1)); done > rows.txt
xargs -P 4 -L 1 sh -c 'i=$0; /Volumes/Blender/Blender.app/Contents/MacOS/Blender -b --python show2.py -- '$S'/bl/out/ap$i.png '$Y' '$D' "$@" 2>&1 | grep -i "error" | tail -2' < rows.txt
