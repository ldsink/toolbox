#!/usr/bin/env bash
set -e

if (( EUID != 0 )); then
  echo "Please run as root" >&2
  exit 1
fi

case "$#:${1:-}:${2:-}" in
  0::|2:--mirror:tencent) host=mirrors.tencent.com ;;
  2:--mirror:aliyun) host=mirrors.aliyun.com ;;
  *) echo "Usage: $0 [--mirror tencent|aliyun]" >&2; exit 2 ;;
esac

# Only rewrite Ubuntu archives, leaving PPAs and commented entries intact.
entry='^[[:space:]]*(deb(-src)?[[:space:]]+(\[[^]]*\][[:space:]]+)?|URIs:[[:space:]]+)'
archive='https?://(([a-zA-Z0-9-]+\.)*ubuntu\.com|mirrors\.(aliyun|tencent|cloud\.tencent)\.com)/ubuntu'
pattern="${entry}${archive}/?([[:space:]]|$)"
rewrite="s#($entry)$archive#\\1https://$host/ubuntu#"
found=false
for file in /etc/apt/sources.list /etc/apt/sources.list.d/ubuntu.sources; do
  [[ -f "$file" ]] || continue
  grep -Eq "$pattern" "$file" || continue
  found=true
  if ! sed -E "$rewrite" "$file" | cmp -s "$file" -; then
    [[ -e "$file.bak" ]] || cp -p "$file" "$file.bak"
    sed -Ei "$rewrite" "$file"
  fi
done
if ! "$found"; then
  echo "No supported Ubuntu archive found" >&2
  exit 1
fi
