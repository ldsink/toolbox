#!/usr/bin/env bash
# ZHOU Cheng <c.zhou@live.com>
# Ubuntu Prune

set -e

if (( EUID != 0 )); then
  echo "Please run as root" >&2
  exit 1
fi

# Purge unused packages
# 1. ubuntu-advantage-tools
# 2. snapd
apt purge ubuntu-advantage-tools snapd -y

# Disable the dynamic MOTD news service
if [ -f /etc/default/motd-news ]; then
    sed -i -E "s/ENABLED=1/ENABLED=0/g" /etc/default/motd-news
fi
