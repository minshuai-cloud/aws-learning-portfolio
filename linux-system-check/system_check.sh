#!/bin/bash
mkdir -p logs
LOG_FILE="logs/system-check-$(date '+%Y%m%d-%H%M%S').log"
{
echo "===== System Check ====="
echo "Time: $(date '+%Y-%m-%d %H:%M:%S')"
echo "Host: $(hostname)"
echo
echo "--- Disk ---"
df -h
echo
echo "--- Memory ---"
free -h
echo
echo "--- Top Processes by CPU ---"
ps aux --sort=-%cpu | head -n 11
echo
echo "--- Service Status ---"
for service in "$@"; do
  echo "$service: $(systemctl is-active "$service")"
done
} | tee "$LOG_FILE"
echo "Log saved to: $LOG_FILE"
