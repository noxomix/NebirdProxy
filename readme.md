docker run -d --rm --name nb-proxy \
  -e NB_SETUP_KEY="55A96B50-1268-4CB0-85F9-A3F438B31D33" \
  -e TARGET_ADDR="10.13.241.20:80" \
  -e LISTEN_PORT=6430 \
  -e NB_SOCKS5_PORT=1080 \
  -e NB_USE_NETSTACK_MODE=true \
  -p 6430:6430 \
  nb-socks-proxy:latest
