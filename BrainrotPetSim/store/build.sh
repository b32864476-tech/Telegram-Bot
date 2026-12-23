#!/bin/sh
# sh store/build.sh [small|big] : (small = without the 1920x1080 ones, big = without the passes) draws the pictures for the Roblox page with a headless Edge or Chrome. Sources: store/src, out/icons, gen/view/worlds
cd "$(dirname "$0")" || exit 1
E="/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"; [ -x "$E" ] || E="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
T=$(mktemp -d)
s() { for i in 1 2; do perl -e 'alarm 20; exec @ARGV' "$E" --headless=new --user-data-dir="$T/$(basename "$1")" --no-first-run --hide-scrollbars --mute-audio --allow-file-access-from-files --force-device-scale-factor=1 --virtual-time-budget=4000 --window-size="$2" --screenshot="$PWD/$1" "file://$(pwd | sed 's/ /%20/g')/src/art.html?$3" >/dev/null 2>&1 && break; done; } # the browser hangs now and then: 20 seconds, then once more
[ "$1" = small ] || { s thumbnail_1_main.png 1920,1080 k=main & s thumbnail_2_duels.png 1920,1080 k=duel & s thumbnail_3_worlds.png 1920,1080 k=worlds & }
s icon.png 1024,1024 k=icon &
wait
[ "$1" = big ] && { rm -rf "$T"; exit; }
p() { s "passes/$1.png" 512,512 "k=pass&i=$2&c=$3&b=$4"; }
p StarterPack StarterPack ff7ab0-b3124e & p 2xCoins PassCoins 5cc8ff-1450c8 x2 & p 2xGems PassGems c58bff-5a1ec0 x2 & p 2xDamage PassDamage ff9a5c-c42a10 x2 & p 2xLuck PassLuck 9b7bff-3a1f9e x2 &
wait
p 3PetSlots PassSlots 5fe0d0-0c6a86 %2B3 & p TripleHatch PassTriple 6fdc62-157a3a x3 & p FastHatch PassFast ffd65a-e07a08 & p VIP PassVIP 5a63b8-171a4a &
wait; rm -rf "$T"
