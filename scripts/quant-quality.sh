#!/bin/bash
# Host B: качество квантов Qwen3.6 — KLD к Q8 (текст EN wiki + код) и HumanEval pass@1.
Q=~/bench/q; mkdir -p $Q; cd $Q
M=~/models/llms/qwen3.6-35b-a3b
HIP=~/llama.cpp/build/bin
# 1) данные
[ -f HumanEval.jsonl.gz ] || curl -sL -o HumanEval.jsonl.gz https://github.com/openai/human-eval/raw/master/data/HumanEval.jsonl.gz
[ -f wiki.test.raw ] || { curl -sL -o wt.zip https://huggingface.co/datasets/ggml-org/ci/resolve/main/wikitext-2-raw-v1.zip && unzip -o -j wt.zip "*wiki.test.raw" >/dev/null; }
[ -f code.txt ] || find ~/llama.cpp/src ~/llama.cpp/tools/server -name "*.cpp" -o -name "*.py" | head -40 | xargs cat > code.txt
ls -la HumanEval.jsonl.gz wiki.test.raw code.txt
# 2) кванты с Host A
for f in Qwen3.6-35B-A3B-UD-Q3_K_XL.gguf Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf; do
  [ -f $M/$f ] || scp -q HOST_A_USB4_IP:${DATA:-/mnt/data}/models/llms/qwen3.6-35b-a3b/$f $M/
done
QUANTS="UD-IQ3_XXS UD-Q3_K_XL UD-IQ4_XS UD-Q4_K_XL"
# 3) KLD: база Q8 на 2 картах, кванты на 1 карте (сток HIP)
for set in wiki code; do
  f=wiki.test.raw; [ $set = code ] && f=code.txt
  [ -f base-$set.kld ] || $HIP/llama-perplexity -m $M/Qwen3.6-35B-A3B-Q8_0.gguf -dev ROCm0,ROCm1 -sm layer -ngl 999 -f $f -c 512 --chunks 80 \
     --kl-divergence-base base-$set.kld > ppl-q8-$set.log 2>&1
  echo "Q8 $set: $(grep -oE 'Final estimate: PPL = [0-9.]+ \+/- [0-9.]+' ppl-q8-$set.log)"
  for q in $QUANTS; do
    HIP_VISIBLE_DEVICES=0 $HIP/llama-perplexity -m $M/Qwen3.6-35B-A3B-$q.gguf -ngl 999 -f $f -c 512 --chunks 80 \
       --kl-divergence-base base-$set.kld --kl-divergence > kld-$q-$set.log 2>&1
    echo "$q $set: $(grep -E '^Mean    PPL\(Q\)|^Mean    KLD|^99.0%   KLD|^Same top p' kld-$q-$set.log | tr -s ' ' | tr '\n' ';')"
  done
done
# 4) HumanEval: рабочий стек Vulkan + MTP на 1 карте; Q8 — rdna tensor + MTP на 2 картах
MTP="-md $M/Qwen3.6-35B-A3B-MTP-ONLY-Q8_0.gguf --spec-type draft-mtp --spec-draft-n-max 3 -ctkd q8_0 -ctvd q8_0"
COMMON="-ngl 999 -c 32768 -fa on -ctk q8_0 -ctv q8_0 --jinja --reasoning-budget 0 --host 127.0.0.1 --port 8090 --parallel 1"
run_he(){ tag=$1; shift
  "$@" > srv-he-$tag.log 2>&1 & S=$!
  for i in $(seq 200); do curl -s localhost:8090/health | grep -q ok && break; sleep 3; done
  python3 ~/bench/q/he.py 8090 $tag
  kill $S; for i in $(seq 20); do kill -0 $S 2>/dev/null || break; sleep 1; done; kill -9 $S 2>/dev/null; sleep 5
}
VK=~/llama.cpp-vulkan/bin
for q in $QUANTS; do run_he $q env LD_LIBRARY_PATH=$VK $VK/llama-server -dev Vulkan1 -m $M/Qwen3.6-35B-A3B-$q.gguf $COMMON $MTP; done
RD=~/llama.cpp-rdna/bin
run_he Q8_0 env LD_LIBRARY_PATH=$RD GGML_CUDA_MMB_RDNA3=0 GGML_CUDA_ALLREDUCE=ce $RD/llama-server -dev ROCm0,ROCm1 -sm tensor -m $M/Qwen3.6-35B-A3B-Q8_0.gguf $COMMON $MTP
echo QUAL_DONE
