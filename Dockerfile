# ---- gost Binary aus offiziellem Image holen ----
FROM ginuerzh/gost:latest AS gost-src

# ---- netbird Binary aus offiziellem Image holen ----
FROM netbirdio/netbird:latest AS netbird-src

# ---- final image ----
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl iproute2 iputils-ping netcat-openbsd \
 && rm -rf /var/lib/apt/lists/*

# kompletten FS vom gost-Image reinziehen (landet unter /gostsrc)
COPY --from=gost-src / /gostsrc
# netbird-Binary direkt kopieren (dort liegt es zuverlässig)
COPY --from=netbird-src /usr/local/bin/netbird /usr/local/bin/netbird

# gost-Binary an einen bekannten Pfad installieren (versucht 3 gängige Orte)
RUN set -eux; \
    for p in /gostsrc/usr/local/bin/gost /gostsrc/usr/bin/gost /gostsrc/bin/gost; do \
      if [ -f "$p" ]; then install -m 0755 "$p" /usr/local/bin/gost; break; fi; \
    done; \
    /usr/local/bin/gost -V >/dev/null

VOLUME ["/var/lib/netbird"]

ENV LISTEN_PORT=6430 \
    NB_SOCKS5_PORT=1080 \
    NB_USE_NETSTACK_MODE=true \
    TARGET_ADDR=10.70.0.42:80

ADD entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 6430
ENTRYPOINT ["/entrypoint.sh"]
