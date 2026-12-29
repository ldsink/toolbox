#!/usr/bin/env bash
set -e

if (( EUID != 0 )); then
  echo "Please run as root" >&2
  exit 1
fi

# shellcheck source=/dev/null
source /etc/os-release
if [[ "$ID" != ubuntu ]]; then
  echo "Only Ubuntu is supported" >&2
  exit 1
fi

if ! grep -qw bbr /proc/sys/net/ipv4/tcp_available_congestion_control; then
  modprobe tcp_bbr
fi
if [[ -d /sys/module/tcp_bbr ]]; then
  echo tcp_bbr > /etc/modules-load.d/tcp_bbr.conf
fi

config=/etc/sysctl.d/90-tcp-bbr.conf
for setting in net.core.default_qdisc=fq net.ipv4.tcp_congestion_control=bbr; do
  if [[ ! -f "$config" ]] || ! grep -Fxq "$setting" "$config"; then
    echo "$setting" >> "$config"
  fi
done
sysctl -p "$config"
