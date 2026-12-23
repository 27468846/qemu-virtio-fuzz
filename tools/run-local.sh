#!/bin/sh
# 本机并行跑同一组 virtio 目标（不依赖 CI）
# 用法: bash tools/run-local.sh /path/to/qemu/build/qemu-fuzz-x86_64 [seconds] [targets]
BIN=${1:?usage: run-local.sh <qemu-fuzz binary> [seconds] [targets]}
SECS=${2:-3000}
TARGETS=${3:-"virtio-9p-synth virtio-blk virtio-scsi virtio-gpu virtio-balloon virtio-rng"}
mkdir -p corpus artifacts logs
i=0
for t in $TARGETS; do
  i=$((i+1))
  mkdir -p corpus/$t
  "$BIN" --fuzz-target=generic-fuzz-$t \
    -max_total_time=$SECS -seed=$((1000 + i * 7)) \
    -rss_limit_mb=2048 -artifact_prefix=artifacts/ -print_final_stats=1 \
    corpus/$t > logs/$t-$i.log 2>&1 &
  echo "[start] $t (pid $!)"
done
wait
echo "=== summary ==="
for f in logs/*.log; do
  printf "%-28s %s\n" "$(basename $f)" "$(grep -o 'Done [0-9]* runs in [0-9]* second(s)' $f | tail -1)"
done
echo "crashes: $(ls artifacts 2>/dev/null | wc -l)"
