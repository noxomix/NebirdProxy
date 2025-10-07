#!/usr/bin/env bash
set -euo pipefail

# --- Konfiguration aus ENV ---
: "${TARGET_ADDR:?TARGET_ADDR (z.B. 10.70.0.42:80) ist erforderlich}"
NB_SETUP_KEY="${NB_SETUP_KEY:-}"
NB_SOCKS5_PORT="${NB_SOCKS5_PORT:-1080}"
LISTEN_PORT="${LISTEN_PORT:-6430}"
NB_USE_NETSTACK_MODE="${NB_USE_NETSTACK_MODE:-true}"
# optional für Self-Hosted:
NB_MANAGEMENT_URL="${NB_MANAGEMENT_URL:-}"
NB_SIGNAL_URL="${NB_SIGNAL_URL:-}"
NB_ADMIN_URL="${NB_ADMIN_URL:-}"

# --- Debug-Infos ---
KEYLEN=$(printf %s "$NB_SETUP_KEY" | wc -c | tr -d ' ')
echo "[info] NB_USE_NETSTACK_MODE=$NB_USE_NETSTACK_MODE NB_SOCKS5_PORT=$NB_SOCKS5_PORT LISTEN_PORT=$LISTEN_PORT"
echo "[info] NB_SETUP_KEY length=$KEYLEN head=$(printf %s "$NB_SETUP_KEY" | cut -c1-8 || true)"

if [ "$KEYLEN" -lt 20 ]; then
  echo "[fatal] NB_SETUP_KEY scheint leer/ungueltig. Bitte neu setzen."
  exit 1
fi

# --- 1) Daemon starten ---
echo "[netbird] starte daemon ..."
netbird service run --log-file console --log-level info &
# Warte bis Socket da ist
for i in $(seq 1 30); do
  if [ -S /var/run/netbird.sock ]; then
    echo "[netbird] daemon socket ok."
    break
  fi
  sleep 0.5
done

# --- 2) Login/Up mit Setup-Key (bis zu 5 Versuche) ---
UP_ARGS=(--log-level debug --log-file console)
[ -n "$NB_MANAGEMENT_URL" ] && UP_ARGS+=(--management-url "$NB_MANAGEMENT_URL")
[ -n "$NB_SIGNAL_URL" ] && UP_ARGS+=(--signal-url "$NB_SIGNAL_URL")

echo "[netbird] verbinde mit Management (bis zu 5 Versuche) ..."
set +e
for try in 1 2 3 4 5; do
  echo "[netbird] up try #$try ..."
  netbird up --setup-key "$NB_SETUP_KEY" "${UP_ARGS[@]}"
  rc=$?
  if [ $rc -eq 0 ]; then
    echo "[netbird] up ok."
    break
  fi
  echo "[warn] netbird up RC=$rc; warte und versuche erneut..."
  sleep 2
done
set -e

# Status ausgeben (nicht fatal, nur Info)
netbird status -d || true

# --- 3) Warten, bis SOCKS5 bereit ist ---
export NB_SOCKS5_LISTENER_PORT="$NB_SOCKS5_PORT"
export NB_USE_NETSTACK_MODE
echo "[wait] warte auf SOCKS5 auf 127.0.0.1:$NB_SOCKS5_PORT ..."
for i in $(seq 1 60); do
  if nc -z 127.0.0.1 "$NB_SOCKS5_PORT" 2>/dev/null; then
    echo "[ok] SOCKS5 ist bereit."
    break
  fi
  sleep 1
done

# --- 4) TCP-Forward starten ---
echo "[gost] :$LISTEN_PORT -> $TARGET_ADDR via SOCKS5:127.0.0.1:$NB_SOCKS5_PORT"
exec /usr/local/bin/gost \
  -L "tcp://:${LISTEN_PORT}/${TARGET_ADDR}" \
  -F "socks5://127.0.0.1:${NB_SOCKS5_PORT}"
