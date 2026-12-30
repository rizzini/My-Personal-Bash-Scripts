#!/bin/bash
get_cpu_values() {
    local _ user nice system idle iowait irq softirq steal
    read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
    total=$((user + nice + system + idle + iowait + irq + softirq + steal))
    echo "$((idle + iowait)) $total"
}
read -r idle1 total1 < <(get_cpu_values)
sleep 0.5
read -r idle2 total2 < <(get_cpu_values)
delta_idle=$((idle2 - idle1))
delta_total=$((total2 - total1))
cpu_usage=$((100 * (delta_total - delta_idle) / delta_total))
if ((cpu_usage > 70)); then
    printf " \e[91m %s%%\e[0m\n" "$cpu_usage"
else
    printf " %s%%" "$cpu_usage"
fi

stamp_file="/tmp/.taskbar_cpu_usage_last_run"
now=$(date +%s)
if [[ ! -f "$stamp_file" ]] || (( now > $(cat "$stamp_file") )); then
    echo $((now + 1)) > "$stamp_file"
    hover_file="/tmp/taskbar_cpu_usage_hover"
    {
        LC_ALL=C top -b -n 2 -d 0.5 -w 512 |
            awk '
                $1 == "PID" { sample++; next }
                sample == 2 && NF >= 12 {
                    name = $12
                    for (i = 13; i <= NF; i++) name = name " " $i
                    if (count < 5 && name !~ /^(chrome|easyeffects|fish|top|kwin_wayland|Xwayland)$/ && name !~ /^kworker\//) {
                        printf "%s -> %.1f%%\n", name, $9
                        count++
                    }
                }' > "$hover_file.$$" &&
            mv -f "$hover_file.$$" "$hover_file"
    } > /dev/null 2>&1 &
fi
