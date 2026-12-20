#!/bin/sh
# Creates the tunnel device when the runtime gives none, then runs OpenVPN in the foreground as PID 1.
set -eu

if [ "${1:-}" = "version" ]; then
    # OpenVPN prints its version with a failure status.
    openvpn --version || true
    exit 0
fi

: "${VPN_CONFIG:=/vpn/client.ovpn}"
[ -r "$VPN_CONFIG" ] || { echo "profile not found or not readable: $VPN_CONFIG" >&2; exit 1; }

if [ ! -c /dev/net/tun ]; then
    mkdir -p /dev/net
    mknod /dev/net/tun c 10 200
    chmod 600 /dev/net/tun
fi

set -- --config "$VPN_CONFIG" --auth-nocache --verb "${VPN_VERB:-3}"
# Without VPN_DNS=true the DNS servers pushed by the VPN are ignored: the container keeps its own.
[ "${VPN_DNS:-false}" = "true" ] || set -- "$@" --pull-filter ignore "dhcp-option"
# VPN_ROUTES=false ignores the pushed routes, default gateway included.
[ "${VPN_ROUTES:-true}" = "true" ] || set -- "$@" --route-nopull
exec openvpn "$@"
