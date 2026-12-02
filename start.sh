#!/bin/sh
set -eu

config=/tmp/relayone-haproxy.cfg
awk -f /opt/relayone/haproxy.cfg.awk </dev/null > "$config"
haproxy -c -f "$config"

case "${1:-}" in
    --check)
        exit 0
        ;;
esac

exec haproxy -W -db -f "$config"
