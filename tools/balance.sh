#!/bin/bash
# 自动试玩平衡测试：24 关 × N 个随机种子，8 路并行
# 用法：tools/balance.sh [种子数] [输出目录] [关卡列表] [起始种子]
# 环境变量 GG_EXTRA 可以追加参数（例如 --difficulty=0）；用 --fixed-fps 让结果不受机器负载影响
N=$1; [ -z "$N" ] && N=3
OUT=$2; [ -z "$OUT" ] && OUT=/tmp/gg-balance
S0=$4; [ -z "$S0" ] && S0=1
LV=$3; [ -z "$LV" ] && LV="$(seq 1 24)"
mkdir -p "$OUT"; cd "$(dirname "$0")/.."
for l in $LV; do for s in $(seq $S0 $((S0+N-1))); do echo "$l $s"; done; done | \
xargs -P 8 -n 2 sh -c 'XDG_DATA_HOME='"$OUT"'/xdg_$0_$1 timeout 900 godot --headless --path . --fixed-fps 60 -- --autolevel=$0 --autoplay --speed=${GG_SPEED:-4} --sim-progress --quit-on-end --no-save --seed=$1 '"$GG_EXTRA"' > '"$OUT"'/l_$0_$1.txt 2>&1; grep -E "^RESULT" '"$OUT"'/l_$0_$1.txt > '"$OUT"'/r_$0_$1.txt'
cat "$OUT"/r_*.txt | sort -V
