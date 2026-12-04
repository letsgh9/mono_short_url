#!/usr/bin/env bash

set -euo pipefail

readonly LOG_FILE="./monitor_opencode.log"
readonly DISK_LIMIT=85
readonly REQUIRED_COMMANDS=(date uptime free df ps awk wc tr)

for command_name in "${REQUIRED_COMMANDS[@]}"; do
    if ! command -v "${command_name}" >/dev/null 2>&1; then
        printf '[ERROR] Brak wymaganej komendy: %s\n' "${command_name}" >&2
        exit 2
    fi
done

if [[ ! -r /proc/loadavg ]]; then
    printf '[ERROR] Nie można odczytać /proc/loadavg\n' >&2
    exit 2
fi

disk_info() {
    local path=$1
    df -hP -- "${path}" | awk 'NR == 2 { print $3 "/" $2 ":" $5 }'
}

disk_percent() {
    local path=$1
    df -P -- "${path}" | awk 'NR == 2 { value = $5; sub(/%$/, "", value); print value }'
}

timestamp=$(date --iso-8601=seconds)
uptime_value=$(uptime -p | tr ' ' '_')
load_average=$(awk '{ print $1 "," $2 "," $3 }' /proc/loadavg)
ram_usage=$(free -m | awk '$1 == "Mem:" { print $3 "/" $2 "MB" }')
root_disk=$(disk_info /)
var_disk=$(disk_info /var)
root_percent=$(disk_percent /)
var_percent=$(disk_percent /var)
top_rss=$(ps -eo pid=,comm=,rss= --sort=-rss | awk '
    NR <= 5 {
        if (NR > 1) {
            printf ","
        }
        printf "%s:%s:%sKB", $1, $2, $3
    }
')

docker_running=NA
if command -v docker >/dev/null 2>&1; then
    if docker_count=$(docker ps -q 2>/dev/null | wc -l | tr -d '[:space:]'); then
        docker_running=${docker_count}
    else
        docker_running=ERROR
    fi
fi

printf 'TIMESTAMP=%s UPTIME=%s LOAD_AVERAGE=%s RAM=%s ROOT_DISK=%s VAR_DISK=%s TOP_RSS=%s DOCKER_RUNNING=%s\n' \
    "${timestamp}" "${uptime_value}" "${load_average}" "${ram_usage}" "${root_disk}" \
    "${var_disk}" "${top_rss}" "${docker_running}" >>"${LOG_FILE}"

if ((root_percent > DISK_LIMIT || var_percent > DISK_LIMIT)); then
    printf '[ALERT] Zajętość dysku przekracza %s%%: /=%s%%, /var=%s%%\n' \
        "${DISK_LIMIT}" "${root_percent}" "${var_percent}" >&2
    exit 1
fi
