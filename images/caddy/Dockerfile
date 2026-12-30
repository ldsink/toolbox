ARG VERSION=2.11.9
FROM caddy:${VERSION}-builder-alpine AS builder
ARG VERSION

# forwardproxy has no Caddy v2 release tag.
RUN xcaddy build v${VERSION} \
 --with github.com/caddy-dns/cloudflare@v0.2.4 \
 --with github.com/caddy-dns/tencentcloud@v0.4.3 \
 --with github.com/caddy-dns/namecheap@v1.0.0 \
 --with github.com/porech/caddy-maxmind-geolocation@v1.0.3 \
 --with github.com/caddyserver/forwardproxy \
 --with github.com/ldsink/caddy-tap@v0.1.0

FROM caddy:${VERSION}-alpine

COPY --from=builder /usr/bin/caddy /usr/bin/caddy

RUN modules="$(caddy list-modules)" && \
    for module in dns.providers.cloudflare dns.providers.tencentcloud dns.providers.namecheap \
                  http.matchers.maxmind_geolocation http.handlers.forward_proxy http.handlers.tap; do \
        echo "$modules" | grep -Fxq "$module" || { echo "Missing Caddy module: $module" >&2; exit 1; }; \
    done
