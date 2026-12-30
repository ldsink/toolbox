#!/usr/bin/env bash
# ZHOU Cheng <c.zhou@live.com>

set -e
# swap 文件路径
SWAP_PATH=/swapfile
# swap 文件大小，单位 MiB
SWAP_SIZE=8192

if (( EUID != 0 )); then
  echo "Please run as root" >&2
  exit 1
fi

if [[ -L "$SWAP_PATH" || ( -e "$SWAP_PATH" && ! -f "$SWAP_PATH" ) ]]; then
  echo "拒绝使用非普通文件或符号链接 $SWAP_PATH" >&2
  exit 1
fi

if [[ ! -e "$SWAP_PATH" ]]; then
  echo "在路径 ${SWAP_PATH} 创建 ${SWAP_SIZE}MiB 的 swap 文件"
  available=$(df -BM --output=avail /)
  available=${available##*$'\n'}
  if (( ${available%M} <= SWAP_SIZE )); then
    echo "根分区可用空间不足，停止创建 swap 文件" >&2
    exit 1
  fi

  tmp=$(mktemp "${SWAP_PATH}.XXXXXX")
  trap 'rm -f -- "$tmp"' EXIT
  dd if=/dev/zero of="$tmp" bs=1M count="$SWAP_SIZE"
  mkswap "$tmp"
  # Only publish a complete file, without replacing a concurrently created path.
  ln -T -- "$tmp" "$SWAP_PATH"
  rm -- "$tmp"
  trap - EXIT
elif [[ $(blkid -p -s TYPE -o value "$SWAP_PATH") != swap ]]; then
  echo "$SWAP_PATH 已存在且不是可识别的 swap 文件，停止操作" >&2
  exit 1
fi

chmod 600 "$SWAP_PATH"
if ! swapon --show=NAME --noheadings --raw | grep -Fxq "$SWAP_PATH"; then
  swapon "$SWAP_PATH"
fi

if ! awk -v path="$SWAP_PATH" '$1 == path && $3 == "swap" { found = 1 } END { exit !found }' /etc/fstab; then
  echo "$SWAP_PATH none swap defaults 0 0" >> /etc/fstab
fi
