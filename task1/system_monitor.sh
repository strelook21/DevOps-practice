#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

if [[ $# -ne 1 || ! $1 =~ ^(START|STOP|STATUS)$ ]]; then
    printf 'Использование: %s START|STOP|STATUS\n' "$0" >&2
    exit 2
fi

if [[ ! -r /proc/stat || ! -r /proc/meminfo || ! -r /proc/loadavg ]] || ! command -v flock >/dev/null; then
    printf 'Для мониторинга требуются Linux с /proc и команда flock.\n' >&2
    exit 1
fi

umask 077
state_dir="${XDG_RUNTIME_DIR:-$HOME/.cache}/system-monitor"
pid_file="$state_dir/monitor.pid"
error_log="$state_dir/monitor.log"
mkdir -p -- "$state_dir"
read -r boot_id < /proc/sys/kernel/random/boot_id

# Serialise commands so that START publishes the PID before another command reads it.
exec 9> "$state_dir/control.lock"
flock -x 9

process_start_time() {
    local pid=$1 stat
    local -a fields
    IFS= read -r stat 2>/dev/null < "/proc/$pid/stat" || return 1
    read -r -a fields <<< "${stat##*) }"
    [[ ${fields[0]:-X} != [ZX] && ${fields[19]:-} =~ ^[0-9]+$ ]] || return 1
    printf '%s\n' "${fields[19]}"
}

monitor_is_running() {
    local saved_start saved_boot current_start
    [[ -f $pid_file ]] || return 1
    read -r monitor_pid saved_start saved_boot < "$pid_file" || return 1
    [[ $monitor_pid =~ ^[1-9][0-9]*$ && $saved_boot == "$boot_id" ]] || return 1
    current_start=$(process_start_time "$monitor_pid") || return 1
    [[ $current_start == "$saved_start" ]]
}

read_cpu() {
    local label user nice system idle iowait irq softirq steal remainder
    read -r label user nice system idle iowait irq softirq steal remainder < /proc/stat
    cpu_idle=$((idle + iowait))
    cpu_total=$((user + nice + system + cpu_idle + irq + softirq + steal))
}

monitor() {
    trap 'exit 0' TERM
    local cpu_idle cpu_total previous_idle previous_total
    local cpu_percent memory disk_percent load_average timestamp report_file
    local header='timestamp;all-memory;free-memory;%memory_used;%cpu_used;%disk_used;load_average_1m'

    read_cpu
    while :; do
        previous_idle=$cpu_idle
        previous_total=$cpu_total
        sleep 5
        read_cpu

        cpu_percent=$(awk -v total="$((cpu_total - previous_total))" \
            -v idle="$((cpu_idle - previous_idle))" 'BEGIN {
                if (total > 0) usage = 100 * (total - idle) / total
                if (usage < 0) usage = 0
                if (usage > 100) usage = 100
                printf "%.2f", usage
            }')
        memory=$(awk '
            $1 == "MemTotal:" { total = $2 }
            $1 == "MemAvailable:" { available = $2 }
            END {
                if (!total || available == "") exit 1
                printf "%.0f;%.0f;%.2f", total, available, 100 * (total - available) / total
            }' /proc/meminfo)
        disk_percent=$(df -P / | awk 'NR == 2 { usage = $(NF - 1); sub(/%$/, "", usage); print usage }')
        read -r load_average _ < /proc/loadavg
        timestamp=$(date -Iseconds)
        report_file="system_report_${timestamp%%T*}.csv"

        {
            if [[ ! -s $report_file ]]; then
                printf '%s\n' "$header"
            fi
            printf '%s;%s;%s;%s;%s\n' "$timestamp" "$memory" "$cpu_percent" "$disk_percent" "$load_average"
        } >> "$report_file"
    done
}

case $1 in
    START)
        if monitor_is_running; then
            printf 'Монитор уже запущен, PID %s.\n' "$monitor_pid"
            exit 0
        fi
        if [[ ! -w . ]]; then
            printf 'Текущий каталог недоступен для записи отчёта.\n' >&2
            exit 1
        fi

        : > "$error_log"
        trap '' HUP
        monitor 9>&- </dev/null >> "$error_log" 2>&1 &
        monitor_pid=$!
        if ! start_time=$(process_start_time "$monitor_pid"); then
            printf 'Не удалось запустить монитор. Журнал: %s\n' "$error_log" >&2
            exit 1
        fi
        if ! printf '%s %s %s\n' "$monitor_pid" "$start_time" "$boot_id" > "$pid_file"; then
            kill -TERM "$monitor_pid" 2>/dev/null || true
            exit 1
        fi
        printf 'Монитор запущен, PID %s.\n' "$monitor_pid"
        ;;
    STOP)
        if ! monitor_is_running; then
            rm -f -- "$pid_file"
            printf 'Монитор не запущен.\n'
            exit 0
        fi

        if ! kill -TERM "$monitor_pid" 2>/dev/null && monitor_is_running; then
            printf 'Не удалось отправить сигнал процессу с PID %s.\n' "$monitor_pid" >&2
            exit 1
        fi
        deadline=$((SECONDS + 7))
        while monitor_is_running; do
            if (( SECONDS >= deadline )); then
                printf 'Монитор с PID %s не завершился вовремя.\n' "$monitor_pid" >&2
                exit 1
            fi
            sleep 0.1
        done
        rm -f -- "$pid_file"
        printf 'Монитор с PID %s остановлен.\n' "$monitor_pid"
        ;;
    STATUS)
        if monitor_is_running; then
            printf 'Монитор запущен, PID %s.\n' "$monitor_pid"
        else
            rm -f -- "$pid_file"
            printf 'Монитор не запущен.\n'
        fi
        ;;
esac
