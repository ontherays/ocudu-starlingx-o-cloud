#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Create the StarlingX bridges and start the controller VMs after a reboot of the KVM host.
# setup_network.sh of the StarlingX virtual-deployment scripts creates stxbr1 to stxbr4.
# It also sets the KVM host address on stxbr1 and adds a NAT rule for the OAM network.
# Install as /usr/local/sbin/stx-vms-up.sh on the KVM host. stx-vms-up.service runs it at boot.

STX_LIBVIRT_DIR="<STX_LIBVIRT_DIR>"   # Folder with setup_network.sh, for example virtual-deployment/libvirt
VMS="controllerstorage-controller-0 controllerstorage-controller-1"   # Start the active controller first
FIRST_VM_DELAY=45                     # Seconds between the first VM and the next VMs

if [[ "$STX_LIBVIRT_DIR" == *"<"* ]]; then
    echo "Set STX_LIBVIRT_DIR in $0." >&2
    exit 1
fi
cd "$STX_LIBVIRT_DIR" || exit 1

# setup_network.sh stops if stxbr1 exists. Then the bridges are already there.
./setup_network.sh || echo "setup_network.sh did not run to the end. Check the bridges with: ip -br link show type bridge" >&2

delay=$FIRST_VM_DELAY
for vm in $VMS; do
    virsh start "$vm" || echo "Cannot start $vm. Check it with: virsh list --all" >&2
    sleep "$delay"
    delay=0
done
