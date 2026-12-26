#!/bin/sh
# rend.sh <pozy po przecinku> - szybki podgląd surowych renderów
export THREE_DIR=/tmp/claude-0/s/944135267093/scratchpad/roj/node_modules/three
B=/tmp/claude-0/s/944135267093/scratchpad/ikony_ukonczenia/done_badge_a
node "$(dirname "$0")/render.mjs" $B/raw $1 | grep -v 'GPU stall'
python3 -c "
from PIL import Image
n='$1'.split(',');b=Image.new('RGB',(770*len(n),840),'#e9dcd8')
for i,k in enumerate(n):
  a=Image.open('$B/raw/%s_r.png'%k).convert('RGBA').resize((768,832),1); b.paste(a,(i*770,4),a)
b.save('$B/v.png')"
