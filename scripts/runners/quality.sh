#!/bin/bash
# Quality suite on one OpenAI-compatible server. usage: quality.sh <port> <model> <tag>
# Same TEXT for both models (item counts fixed), so token counts differ by tokenizer.
PORT=$1; MODEL=$2; TAG=$3; cd ~/bench; OUT=~/bench/quality-$TAG.log
sed "s/\"model\": \"q\"/\"model\": \"$MODEL\"/" opt-edit.py > /tmp/opt-edit-$TAG.py
{
echo "=== $TAG $(date +%T) needle 3000 items"; timeout 1800 python3 needle.py $PORT 3000
echo "=== $TAG $(date +%T) needle 7000 items"; timeout 2400 python3 needle.py $PORT 7000
echo "=== $TAG $(date +%T) lc_reason 7000 items"; timeout 3000 python3 lc_reason.py $PORT 7000 $MODEL
echo "=== $TAG $(date +%T) code edit x3"; timeout 1800 python3 /tmp/opt-edit-$TAG.py $PORT $TAG 3
echo "=== $TAG $(date +%T) DONE"
} > $OUT 2>&1
