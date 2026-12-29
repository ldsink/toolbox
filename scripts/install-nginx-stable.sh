#!/usr/bin/env bash
set -eo pipefail

if (( EUID != 0 )); then
  echo "Please run as root" >&2
  exit 1
fi

# shellcheck source=/dev/null
source /etc/os-release
if [[ "$ID" != ubuntu || -z "$VERSION_CODENAME" ]]; then
  echo "Only Ubuntu is supported" >&2
  exit 1
fi

apt-get install -y curl gnupg ca-certificates
key=$(mktemp)
trap 'rm -- "$key"' EXIT
curl -fsSL https://nginx.org/keys/nginx_signing.key -o "$key"
if ! gpg --show-keys --with-colons "$key" | grep -F 'fpr:::::::::573BFD6B3D8FBC641079A6ABABF5BD827BD9BF62:'; then
  echo "Unexpected nginx signing key" >&2
  exit 1
fi
install -Dm644 "$key" /etc/apt/keyrings/nginx.asc
echo "deb [signed-by=/etc/apt/keyrings/nginx.asc] https://nginx.org/packages/ubuntu $VERSION_CODENAME nginx" > /etc/apt/sources.list.d/nginx.list
apt-get update
apt-get install -y nginx
