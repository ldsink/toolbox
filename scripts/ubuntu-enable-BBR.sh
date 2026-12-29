#!/usr/bin/env bash
set -eo pipefail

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

config=/etc/sysctl.d/90-tcp-bbr.conf
if [[ -L "$config" || ( -e "$config" && ! -f "$config" ) ]]; then
  echo "Refusing to replace $config" >&2
  exit 1
fi

export LC_ALL=C
settings=(net.core.default_qdisc=fq net.ipv4.tcp_congestion_control=bbr)

# Only later files can override our settings at boot.
systemd-analyze cat-config sysctl.d | awk -v config="${config##*/}" '
  /^# \/.*\/sysctl[.]d\/[^/]+[.]conf$/ {
    file = $2
    name = file
    sub(/^.*\//, "", name)
    next
  }
  name > config {
    gsub("/", ".")
    gsub(/[[:space:]]/, "")
    sub(/^-/, "")
    if (/^net[.]core[.]default_qdisc=/) fq = ($0 == "net.core.default_qdisc=fq" ? "" : file)
    if (/^net[.]ipv4[.]tcp_congestion_control=/) bbr = ($0 == "net.ipv4.tcp_congestion_control=bbr" ? "" : file)
  }
  END {
    if (fq) print "Conflicting default_qdisc in " fq > "/dev/stderr"
    if (bbr) print "Conflicting tcp_congestion_control in " bbr > "/dev/stderr"
    if (fq || bbr) exit 1
  }'

if ! grep -qw bbr /proc/sys/net/ipv4/tcp_available_congestion_control; then
  if ! modprobe tcp_bbr || ! grep -qw bbr /proc/sys/net/ipv4/tcp_available_congestion_control; then
    echo "BBR unavailable on kernel $(uname -r). Check tcp_bbr support and module loading permissions." >&2
    exit 1
  fi
fi

for setting in "${settings[@]}"; do
  key=${setting%=*}
  value=${setting#*=}
  if [[ $(sysctl -n "$key") != "$value" ]]; then
    sysctl -w "$setting"
  fi
  if [[ $(sysctl -n "$key") != "$value" ]]; then
    echo "Failed to apply $setting" >&2
    exit 1
  fi
done

modules=$(systemd-analyze cat-config modules-load.d)
if grep -q '^tcp_bbr ' /proc/modules && ! grep -Eq '^[[:space:]]*tcp_bbr[[:space:]]*$' <<< "$modules"; then
  printf '\ntcp_bbr\n' >> /etc/modules-load.d/tcp_bbr.conf
fi

tmp=$(mktemp)
trap 'rm -- "$tmp"' EXIT
if [[ -f "$config" ]]; then
  awk '!/^[[:space:]]*-?net[./](core[./]default_qdisc|ipv4[./]tcp_congestion_control)[[:space:]]*=/' "$config" > "$tmp"
fi
printf '%s\n' "${settings[@]}" >> "$tmp"
if ! cmp -s "$tmp" "$config"; then
  install -m644 "$tmp" "$config"
fi
sysctl net.core.default_qdisc net.ipv4.tcp_congestion_control
