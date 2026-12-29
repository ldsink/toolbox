#!/usr/bin/env bash
set -e

if (( EUID != 0 )); then
  echo "Please run as root" >&2
  exit 1
fi

head=/etc/resolvconf/resolv.conf.d/head
if [[ ! -f "$head" || ! -x /sbin/resolvconf ]]; then
  echo "This script requires resolvconf and $head" >&2
  exit 1
fi

case "${1:-set}" in
  set)
    [[ -e "$head.save" ]] || cp -p "$head" "$head.save"
    cat > "$head" <<CONFIG
options attempts=2 timeout=2 rotate
nameserver 119.29.29.29
nameserver 182.254.116.116
nameserver 223.5.5.5
nameserver 223.6.6.6
CONFIG
    ;;
  restore)
    cp "$head.save" "$head"
    ;;
  *) echo "Usage: $0 [set|restore]" >&2; exit 2 ;;
esac

/sbin/resolvconf -u
cat /etc/resolv.conf
