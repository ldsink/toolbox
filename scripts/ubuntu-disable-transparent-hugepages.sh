#!/usr/bin/env bash
### BEGIN INIT INFO
# Provides:          disable-transparent-hugepages
# Required-Start:    $local_fs
# Required-Stop:
# X-Start-Before:    mongod mongodb-mms-automation-agent
# Default-Start:     2 3 4 5
# Default-Stop:      0 1 6
# Short-Description: Disable Linux transparent huge pages
# Description:       Disable Linux transparent huge pages, to improve
#                    database performance.
### END INIT INFO

set -e

case "${1:-install}" in
  install)
    if (( EUID != 0 )); then
      echo "Please run as root" >&2
      exit 1
    fi
    install -m755 "$0" /etc/init.d/disable-transparent-hugepages
    update-rc.d disable-transparent-hugepages defaults
    echo "Reboot to disable transparent huge pages."
    ;;
  start)
    for dir in /sys/kernel/mm/{transparent_hugepage,redhat_transparent_hugepage}; do
      [[ -d "$dir" ]] || continue
      echo never > "$dir/enabled"
      echo never > "$dir/defrag"
      if [[ -f "$dir/khugepaged/defrag" ]]; then
        case $(< "$dir/khugepaged/defrag") in
          0|1) echo 0 > "$dir/khugepaged/defrag" ;;
          *) echo no > "$dir/khugepaged/defrag" ;;
        esac
      fi
      break
    done
    ;;
  stop) ;;
  *) echo "Usage: $0 [install|start|stop]" >&2; exit 2 ;;
esac
