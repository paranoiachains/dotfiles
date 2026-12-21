#!/usr/bin/env bash
set -euo pipefail

read -r cpu u1 n1 s1 i1 w1 q1 sq1 st1 rest </proc/stat
prev_idle=$((i1 + w1))
prev_total=$((u1 + n1 + s1 + i1 + w1 + q1 + sq1 + st1))

sleep 0.25

read -r cpu u2 n2 s2 i2 w2 q2 sq2 st2 rest </proc/stat
cur_idle=$((i2 + w2))
cur_total=$((u2 + n2 + s2 + i2 + w2 + q2 + sq2 + st2))

dt=$((cur_total - prev_total))
di=$((cur_idle - prev_idle))

if ((dt > 0)); then
	cpu_pct=$((100 * (dt - di) / dt))
else
	cpu_pct=0
fi

mem_total=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
mem_avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
mem_used=$(awk -v t="$mem_total" -v a="$mem_avail" 'BEGIN { printf "%.1f", (t-a)/1048576 }')

temp=0
for hw in /sys/class/hwmon/hwmon*; do
	if [[ "$(cat "$hw/name" 2>/dev/null)" == "k10temp" ]]; then
		raw=$(cat "$hw/temp1_input" 2>/dev/null || echo 0)
		temp=$((raw / 1000))
		break
	fi
done

disk=$(df --output=pcent / | tail -1 | tr -dc '0-9')

printf '%s\n%s\n%s\n%s\n' "$cpu_pct" "$mem_used" "$temp" "$disk"
