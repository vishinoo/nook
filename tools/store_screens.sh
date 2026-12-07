#!/bin/zsh
# Renders App Store screenshots (6.9" iPhone, 1320x2868) of the game in app mode with headless Chrome.
#   tools/store_screens.sh
set -e
ROOT=${0:A:h:h}
OUT=$ROOT/docs/store/screens
TMP=$(mktemp -d)
mkdir -p $OUT
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
BASE="file://$ROOT/mockup/look.html?app=1&nogift&notrans&bed=0&pt=600"

shot() { # name, extra query
  cat > $TMP/frame.html <<EOF
<!doctype html><html><body style="margin:0;background:#cde7b8">
<iframe src="$BASE&$2" style="width:440px;height:956px;border:0;display:block"></iframe></body></html>
EOF
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --force-device-scale-factor=3 \
    --window-size=440,1100 --virtual-time-budget=${3:-3000} --user-data-dir=$TMP/profile-$1 \
    --screenshot=$TMP/$1.png "file://$TMP/frame.html" 2>/dev/null
  python3 -c "from PIL import Image; Image.open('$TMP/$1.png').crop((0,0,1320,2868)).convert('RGB').save('$OUT/$1.png')"
  echo "  $OUT/$1.png"
}

shot 1-house "add=dog,bunny,frog&seq=e_tv,7"
shot 2-knock "add=bunny&seq=knock,1.6"
shot 3-new-friend "add=bunny&seq=knock,1,open,5.5"
shot 4-games "add=dog&sheet=games" 4000
shot 5-dojo "seq=rested,g_dojo,2.2,dojo_ok,0.1"
shot 6-friends "add=dog,bunny,penguin&seq=90&sheet=friends" 4000
rm -rf $TMP
