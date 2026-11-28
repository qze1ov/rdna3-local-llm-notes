#!/bin/bash
# Тернарный bisect 4ed88da2e (good) .. 212c547fe (bad): за шаг 2 коммита — Host A и Host B параллельно.
# Шаг 0: подозреваемый 054a1babf (Rotate K/V read order) и его родитель.
cd ~/llama.cpp
mapfile -t L < <(git rev-list --reverse --ancestry-path 4ed88da2e..212c547fe)
N=${#L[@]}; idx(){ for i in "${!L[@]}"; do [[ ${L[$i]} == $1* ]] && { echo $i; return; }; done; echo -1; }
log(){ echo "[$(date +%H:%M:%S)] $*"; }
good=-1; bad=$((N-1))   # индексы в L; -1 = 4ed88da2e
pair(){ # $1 $2 = индексы; печатает результаты (локально и на Host B)
  ca=${L[$1]:0:10}; cb=${L[$2]:0:10}
  log "проверяю Host A:$ca ($(git log -1 --format=%s $ca | cut -c1-60))  Host B:$cb ($(git log -1 --format=%s $cb | cut -c1-60))"
  bash ~/bench/test-commit.sh $ca > ~/bench/bisect/run-$ca.txt 2>&1 &
  P1=$!
  ssh HOST_B_USB4_IP "bash ~/bench/test-commit.sh $cb" > ~/bench/bisect/run-$cb.txt 2>&1
  wait $P1
  RA=$(grep RESULT ~/bench/bisect/run-$ca.txt | awk '{print $3}'); RB=$(grep RESULT ~/bench/bisect/run-$cb.txt | awk '{print $3}')
  log "  $(grep RESULT ~/bench/bisect/run-$ca.txt)"; log "  $(grep RESULT ~/bench/bisect/run-$cb.txt)"
}
mkdir -p ~/bench/bisect
log "коммитов в диапазоне: $N"
s=$(idx 054a1babf); log "подозреваемый 054a1babf = индекс $s"
if [ $s -ge 1 ]; then
  pair $((s-1)) $s
  if [ "$RA" = GOOD ] && [ "$RB" = BAD ]; then log "ВИНОВНИК: ${L[$s]:0:10} $(git log -1 --format=%s ${L[$s]})"; echo BISECT_DONE; exit; fi
  [ "$RA" = BAD ] && bad=$((s-1))
  [ "$RA" = GOOD ] && good=$((s-1))
  [ "$RB" = GOOD ] && good=$s
  [ "$RB" = BAD ] && [ $s -lt $bad ] && bad=$s
fi
while [ $((bad - good)) -gt 1 ]; do
  span=$((bad - good)); a=$((good + span/3)); b=$((good + 2*span/3))
  [ $a -le $good ] && a=$((good+1)); [ $b -le $a ] && b=$((a+1)); [ $b -ge $bad ] && b=$((bad-1))
  if [ $a -ge $bad ]; then break; fi
  if [ $a = $b ]; then
    bash ~/bench/test-commit.sh ${L[$a]:0:10} > ~/bench/bisect/run-a.txt 2>&1; RA=$(grep RESULT ~/bench/bisect/run-a.txt | awk '{print $3}'); log "  $(grep RESULT ~/bench/bisect/run-a.txt)"
    [ "$RA" = BAD ] && bad=$a || good=$a
  else
    pair $a $b
    if [ "$RA" = BUILDFAIL ] || [ "$RB" = BUILDFAIL ]; then log "сборка упала — стоп"; break; fi
    if [ "$RA" = BAD ]; then bad=$a; elif [ "$RB" = BAD ]; then good=$a; bad=$b; else good=$b; fi
  fi
  log "диапазон: good=${L[$good]:0:10} bad=${L[$bad]:0:10} (осталось $((bad-good)) коммитов)"
done
log "ПЕРВЫЙ ПЛОХОЙ: ${L[$bad]:0:10} $(git log -1 --format='%s (%cd)' --date=short ${L[$bad]})"
echo BISECT_DONE
