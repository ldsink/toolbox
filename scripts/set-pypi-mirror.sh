#!/usr/bin/env bash
set -e

case "$#:${1:-}:${2:-}" in
  0::|2:--mirror:tencent) host=mirrors.cloud.tencent.com ;;
  2:--mirror:aliyun) host=mirrors.aliyun.com ;;
  *) echo "Usage: $0 [--mirror tencent|aliyun]" >&2; exit 2 ;;
esac

python3 -m pip config --user set global.index-url "https://$host/pypi/simple/"
