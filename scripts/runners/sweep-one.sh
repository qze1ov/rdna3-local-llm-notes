#!/bin/bash
# Полный прогон 29 длин на одной карте, рассуждения выключены. usage: sweep-one.sh <bin_dir> <dev 0|1> <tag>
B=$1; D=$2; TAG=$3; OUT=~/bench/pr32201; P=$((8095 + D))
M=$(ls ${DATA:-/mnt/data}/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf ~/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf 2>/dev/null | head -1)
HIP_VISIBLE_DEVICES=0,1 LD_LIBRARY_PATH=$B $B/llama-server -m $M -dev ROCm$D -ngl 999 -fa on -c 65536 -np 1 --jinja --reasoning-budget 0 --host 127.0.0.1 --port $P > $OUT/full-$TAG.log 2>&1 &
S=$!
for i in $(seq 100); do curl -s localhost:$P/health | grep -q ok && break; sleep 3; done
V=$($B/llama-server --version 2>&1 | grep -oE "version: [0-9]+ \([0-9a-f]+\)")
R=""; for t in $(seq 7 2 61) 63; do
  n=$(( t * 1000 * 10 / 265 )); [ $t = 63 ] && n=$(( 62 * 1000 * 10 / 265 ))
  r=$(DUMP=$OUT/fdump-$TAG-${t}K.txt python3 ~/bench/prcheck.py $P $n); R="$R $r"
done
kill $S; sleep 5
echo "FULL $TAG [$V] gpu$D:$R | BAD $(echo "$R" | grep -o BAD | wc -l)/29"
