#!/usr/bin/env bash
# Prints one JSON line of system stats every 2 seconds. Read by Sys.qml.
# Per-core load from /proc/stat deltas; top processes from the second frame of top (the first is inaccurate).
iface=$(ip route show default 2>/dev/null | awk '{print $5; exit}')
read -r _ u n s i w x y z _ < /proc/stat; pt=$((u+n+s+i+w+x+y+z)); pi=$((i+w))
prx=$(cat /sys/class/net/$iface/statistics/rx_bytes 2>/dev/null || echo 0)
ptx=$(cat /sys/class/net/$iface/statistics/tx_bytes 2>/dev/null || echo 0)
gpu=$(ls -d /sys/class/drm/card[0-9] | head -1)
percore() { awk '/^cpu[0-9]/{print $2+$3+$4+$5+$6+$7+$8+$9, $5+$6}' /proc/stat; }
cprev=$(percore)
hw() { for h in /sys/class/hwmon/hwmon*; do [ "$(cat $h/name)" = "$1" ] && cat $h/temp1_input && return; done; echo 0; }
while sleep 1; do
  # ~1 s: top processes by current CPU use (name and %), as JSON pairs
  procs=$(top -b -n 2 -d 1 -o %CPU -w 512 2>/dev/null | awk '/^ *PID/{f++; next} f==2 && n<5 && $12!="top" {gsub(/"/,"",$12); printf "%s[\"%s\",%.1f]", (n++?",":""), $12, $9}')
  read -r _ u n s i w x y z _ < /proc/stat; t=$((u+n+s+i+w+x+y+z)); id=$((i+w))
  cpu=$(( (100*((t-pt)-(id-pi))) / ((t-pt)>0 ? (t-pt) : 1) )); pt=$t; pi=$id
  read -r mt ma < <(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print t, a}' /proc/meminfo)
  rx=$(cat /sys/class/net/$iface/statistics/rx_bytes 2>/dev/null || echo 0)
  tx=$(cat /sys/class/net/$iface/statistics/tx_bytes 2>/dev/null || echo 0)
  down=$(( (rx-prx)/2 )); up=$(( (tx-ptx)/2 )); prx=$rx; ptx=$tx
  # ponytail: Intel iGPU has no busy% in sysfs, so GPU load = current/max clock. Swap for intel_gpu_top if you want real load.
  ga=$(cat $gpu/gt_act_freq_mhz 2>/dev/null || echo 0); gm=$(cat $gpu/gt_max_freq_mhz 2>/dev/null || echo 1)
  read -r dsize dused disk < <(df -B1 --output=size,used,pcent / | tail -1 | tr -d '%')
  ssid=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '$1=="yes"{print $2; exit}')
  wifi=$(nmcli radio wifi 2>/dev/null)
  cnow=$(percore)
  cores=$(paste -d' ' <(echo "$cprev") <(echo "$cnow") | awk '{dt=$3-$1; di=$4-$2; printf "%s%d", (NR>1?",":""), (dt>0 ? 100*(dt-di)/dt : 0)}'); cprev=$cnow
  printf '{"cpu":%d,"memUsed":%d,"memTotal":%d,"gpu":%d,"disk":%d,"cpuTemp":%d,"sysTemp":%d,"down":%d,"up":%d,"uptime":%d,"ssid":"%s","wifi":%s,"diskUsed":%d,"diskTotal":%d,"gpuMhz":%d,"gpuMaxMhz":%d,"cores":[%s],"procs":[%s]}\n' \
    $cpu $(( (mt-ma)*1024 )) $(( mt*1024 )) $(( 100*ga/gm )) ${disk:-0} $(( $(hw coretemp)/1000 )) $(( $(hw acpitz)/1000 )) \
    $down $up $(cut -d. -f1 /proc/uptime) "$(printf %s "$ssid" | tr -d '\\"')" "$([ "$wifi" = enabled ] && echo true || echo false)" "${dused:-0}" "${dsize:-1}" "$ga" "$gm" "$cores" "$procs"
done
