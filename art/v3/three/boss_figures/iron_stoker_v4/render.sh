#!/bin/bash
# THREE_DIR=<pakiet three> [PX=64] ./render.sh <raw> [a:0 …] – bufory bryły
H=$(cd "$(dirname "$0")" && pwd); R=$1; shift; node "$H/render.mjs" "$R" ${@:-a:0}
