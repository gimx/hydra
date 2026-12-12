#!/bin/sh
# Serial console of the Hydra connected to rpevse (115200 Bd). Exit: Ctrl-] (miniterm) / Ctrl-A Ctrl-X (picocom).
# Env: RPEVSE_HOST (default rpevse), HYDRA_PORT (default: the only /dev/serial/by-id/* entry), HYDRA_BAUD (default 115200)
set -eu
HOST=${RPEVSE_HOST:-rpevse}
ssh -t "$HOST" "PORT='${HYDRA_PORT:-}'; BAUD='${HYDRA_BAUD:-115200}'"'
[ -n "$PORT" ] || PORT=$(ls /dev/serial/by-id/* 2>/dev/null | head -n1)
[ -n "$PORT" ] || { echo "no USB serial device on $(hostname)" >&2; exit 1; }
echo "port: $PORT"
if command -v picocom >/dev/null; then exec picocom -b "$BAUD" "$PORT"; fi
exec python3 -m serial.tools.miniterm "$PORT" "$BAUD"'
