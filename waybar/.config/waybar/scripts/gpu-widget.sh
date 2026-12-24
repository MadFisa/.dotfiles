#!/usr/bin/env bash

BARS=(▁ ▂ ▃ ▄ ▅ ▆ ▇ █)
HIST_FILE="/tmp/waybar_gpu_hist"
HIST_LEN=6

# Query NVIDIA GPU stats (first GPU)
STATS=$(nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw \
  --format=csv,noheader,nounits | head -n 1)

if [[ -z "$STATS" ]]; then
  printf '{"text":"   N/A","tooltip":"nvidia-smi failed"}\n'
  exit 1
fi

IFS=',' read -r UTIL MEM_USED MEM_TOTAL TEMP POWER <<< "$STATS"
UTIL=$(echo "$UTIL" | tr -d ' ')
MEM_USED=$(echo "$MEM_USED" | tr -d ' ')
MEM_TOTAL=$(echo "$MEM_TOTAL" | tr -d ' ')
TEMP=$(echo "$TEMP" | tr -d ' ')
POWER=$(echo "$POWER" | tr -d ' ')

# Convert MiB to GiB using awk
read -r USED_GIB TOTAL_GIB USED_GIB2 TOTAL_GIB2 <<< $(awk \
  "BEGIN {printf \"%.1f %.1f %.2f %.2f\", $MEM_USED/1024, $MEM_TOTAL/1024, $MEM_USED/1024, $MEM_TOTAL/1024}")

# Pick bar glyph for current utilization (0-7)
IDX=$(( UTIL * 7 / 100 ))
(( IDX > 7 )) && IDX=7
BAR=${BARS[$IDX]}

# Update rolling sparkline history
HIST=$(cat "$HIST_FILE" 2>/dev/null)
HIST="${HIST}${BAR}"
while (( ${#HIST} < HIST_LEN )); do
  HIST="▁${HIST}"
done
HIST="${HIST: -$HIST_LEN}"
printf '%s' "$HIST" > "$HIST_FILE"

# Set CSS class based on load
if (( UTIL >= 90 )); then
  CLASS="critical"
elif (( UTIL >= 70 )); then
  CLASS="warning"
else
  CLASS="normal"
fi

printf '{"text":"   %s %s%% | %s/%sG","tooltip":"GPU Load: %s%% (%s°C)\\nVRAM: %s / %s GiB\\nPower: %sW","class":"%s","percentage":%s}\n' \
  "$HIST" "$UTIL" "$USED_GIB" "$TOTAL_GIB" \
  "$UTIL" "$TEMP" "$USED_GIB2" "$TOTAL_GIB2" "$POWER" \
  "$CLASS" "$UTIL"

