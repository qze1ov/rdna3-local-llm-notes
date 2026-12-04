#!/bin/bash
# q4cmp.sh — одинаковый набор тестов для одного сервера. usage: q4cmp.sh <port> <model> <tag> <dir>
# speed (engine_compare.py: 1/2/4 запроса + длинные промпты) + quality (needle 3000/7000, lc_reason 7000, правка кода x3)
PORT=$1; MODEL=$2; TAG=$3; D=$4; cd $D; OUT=$D/cmp-$TAG.log
sed "s/\"model\": \"q\"/\"model\": \"$MODEL\"/" opt-edit.py > /tmp/opt-edit-$TAG.py
{
echo "=== $TAG $(date +%T) speed"; timeout 3600 python3 engine_compare.py $TAG http://127.0.0.1:$PORT $MODEL 1,2,4
echo "=== $TAG $(date +%T) needle 3000 items"; timeout 1800 python3 needle.py $PORT 3000
echo "=== $TAG $(date +%T) needle 7000 items"; timeout 2400 python3 needle.py $PORT 7000
echo "=== $TAG $(date +%T) lc_reason 7000 items"; timeout 3000 python3 lc_reason.py $PORT 7000 $MODEL
echo "=== $TAG $(date +%T) code edit x3"; timeout 1800 python3 /tmp/opt-edit-$TAG.py $PORT $TAG 3
echo "=== $TAG $(date +%T) DONE"
} > $OUT 2>&1
rm -f /tmp/opt-edit-$TAG.py
