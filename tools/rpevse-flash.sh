#!/bin/sh
# Flash a Hydra firmware .hex to the Uno that is connected by USB to rpevse.
# Copies the hex to the Pi and runs avrdude there (Optiboot, 115200 Bd, DTR reset).
#
# Usage: tools/rpevse-flash.sh [firmware.hex]
#        (default: .pio/build/uno/firmware.hex; also used by `pio run -e rpevse -t upload`)
# Env:   RPEVSE_HOST  ssh host (default: rpevse, see ~/.ssh/config)
#        HYDRA_PORT   serial device on the Pi (default: the only /dev/serial/by-id/* entry)
set -eu

HEX=${1:-.pio/build/uno/firmware.hex}
HOST=${RPEVSE_HOST:-rpevse}
PORT=${HYDRA_PORT:-}
REMOTE_HEX=/tmp/hydra-firmware.hex

[ -f "$HEX" ] || { echo "no such file: $HEX (run: pio run)" >&2; exit 1; }

echo "== copy $HEX -> $HOST:$REMOTE_HEX"
scp -q "$HEX" "$HOST:$REMOTE_HEX"

echo "== flash on $HOST"
ssh "$HOST" "PORT='$PORT' REMOTE_HEX='$REMOTE_HEX' sh -s" <<'EOF'
set -eu
command -v avrdude >/dev/null || { echo "avrdude missing on $(hostname): sudo apt-get install avrdude" >&2; exit 1; }
if [ -z "$PORT" ]; then
    set -- /dev/serial/by-id/*
    if [ "$#" -ne 1 ] || [ ! -e "$1" ]; then
        echo "found $# USB serial devices, set HYDRA_PORT:" >&2; ls -l /dev/serial/by-id/ >&2 || true; exit 1
    fi
    PORT=$1
fi
echo "port: $PORT -> $(readlink -f "$PORT")"
if command -v fuser >/dev/null && fuser "$(readlink -f "$PORT")" >/dev/null 2>&1; then
    echo "port is in use (pyPLC or a monitor?):" >&2; fuser -v "$(readlink -f "$PORT")" >&2; exit 1
fi
avrdude -p atmega328p -c arduino -b 115200 -P "$PORT" -D -U "flash:w:$REMOTE_HEX:i"
rm -f "$REMOTE_HEX"
EOF
