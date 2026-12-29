#!/usr/bin/env bash
# ZHOU Cheng <c.zhou@live.com>

set -e
# swap 文件路径
SWAP_PATH=/swapfile
# swap 文件大小，单位 MiB
SWAP_SIZE=8192

# Run as root
if [ "$(id -u)" -ne "0" ]; then
  echo "Please run as root"
  exit 1
fi

if [[ -L "$SWAP_PATH" || ( -e "$SWAP_PATH" && ! -f "$SWAP_PATH" ) ]]; then
  echo "拒绝使用非普通文件或符号链接 $SWAP_PATH" >&2
  exit 1
fi

if [[ ! -e "$SWAP_PATH" ]]; then
  echo "在路径 ${SWAP_PATH} 创建 ${SWAP_SIZE}MiB 的 swap 文件"
  umask 077
  dd if=/dev/zero of="$SWAP_PATH" bs=1M count="$SWAP_SIZE" conv=excl
  mkswap "$SWAP_PATH"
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
