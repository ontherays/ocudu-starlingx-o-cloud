#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# N6 forwarding on the core host: the phones in the UE pool reach the network behind N6_NIC.
# Install as /usr/local/sbin/n6-forwarding.sh. n6-forwarding.service runs it at boot.

N6_NIC="<N6_NIC>"          # NIC with the route to the internet or to the data network
UE_SUBNET="10.45.0.0/16"   # UE pool of open5gs/all_open5gs.yaml

if [[ "$N6_NIC" == *"<"* ]]; then
    echo "Set N6_NIC in $0." >&2
    exit 1
fi

# Add a rule one time: remove an equal rule first, then add it.
ensure() {
    local table="$1" action="$2"
    shift 2
    iptables -t "$table" -D "$@" 2>/dev/null
    iptables -t "$table" "$action" "$@"
}

sysctl -w net.ipv4.ip_forward=1 || exit 1
ensure nat -A POSTROUTING -s "$UE_SUBNET" -o "$N6_NIC" -j MASQUERADE || exit 1
ensure filter -I FORWARD -s "$UE_SUBNET" -i ogstun -o "$N6_NIC" -j ACCEPT || exit 1
ensure filter -I FORWARD -d "$UE_SUBNET" -i "$N6_NIC" -o ogstun \
    -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT || exit 1
echo "N6 forwarding is set for $UE_SUBNET through $N6_NIC."
