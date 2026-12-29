#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Set trust on and spoof check off for the fronthaul VF of the gNB or the DU.
# The RU sends uplink frames to the DU MAC. The VF receives them only in promiscuous
# mode, and the NIC allows promiscuous mode only on a trusted VF. A reboot clears both settings.
# Install as /etc/ocudu/fh-vf-trust.sh on the worker. fh-vf-trust.service runs it at boot.

FH_NIC="<FH_NIC>"                  # Physical function (PF) that owns the fronthaul VF
VF_PCI_ADDRESS="<VF_PCI_ADDRESS>"  # PCI address of the fronthaul VF
WAIT_SECONDS=300                   # Longest wait for the VF after boot

# Print the VF index of VF_PCI_ADDRESS on FH_NIC.
vf_index() {
    local link
    for link in /sys/class/net/"$FH_NIC"/device/virtfn*; do
        [ -e "$link" ] || continue
        if [ "$(basename "$(readlink -f "$link")")" = "$VF_PCI_ADDRESS" ]; then
            echo "${link##*virtfn}"
            return 0
        fi
    done
    return 1
}

if [[ "$FH_NIC$VF_PCI_ADDRESS" == *"<"* ]]; then
    echo "Set FH_NIC and VF_PCI_ADDRESS in $0." >&2
    exit 1
fi

index=""
for ((i = 0; i < WAIT_SECONDS; i++)); do
    index=$(vf_index) && break
    sleep 1
done
if [ -z "$index" ]; then
    echo "VF $VF_PCI_ADDRESS not found on $FH_NIC after $WAIT_SECONDS seconds." >&2
    exit 1
fi

ip link set dev "$FH_NIC" vf "$index" trust on || exit 1
ip link set dev "$FH_NIC" vf "$index" spoofchk off || exit 1
echo "VF $index ($VF_PCI_ADDRESS) on $FH_NIC: trust on, spoof check off."
ip -d link show dev "$FH_NIC" | grep -E "^ +vf $index "
