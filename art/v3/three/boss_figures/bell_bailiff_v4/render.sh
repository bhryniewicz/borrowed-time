#!/bin/bash
# THREE_DIR=<pakiet three> ./render.sh <raw> [a:0 b:0 …] – bufory bryły
H=$(cd "$(dirname "$0")" && pwd); R=$1; shift; node "$H/render.mjs" "$H" "$R" ${@:-a:0 b:0}
