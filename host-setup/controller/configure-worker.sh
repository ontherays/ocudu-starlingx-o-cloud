#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Configure the locked worker for the gNB: fronthaul SR-IOV, CPUs, hugepages, kernel and PTP.
# Run on controller-0 as sysadmin, after the worker install and before its first unlock.
# After a stop, correct the cause and run it again: each add step skips an object that exists.
# The values below are for 2 sockets of 16 cores with the fronthaul NIC on NUMA node 1.

set -euo pipefail

WORKER="worker-0"
FH_NIC="<FH_NIC>"            # fronthaul port, as "system host-port-list" shows it
FH_MTU=9216
FH_NUM_VFS=4
FH_VF_IF="sriov-fh"
FH_DATANET="fronthaul"       # the chart resource is intel.com/pci_sriov_net_<FH_DATANET>
PLATFORM_CORES_P0=4
PLATFORM_CORES_P1=1
ISOLATED_CORES_P1=15
HUGEPAGES_1G_P0=15
HUGEPAGES_1G_P1=45
PTP_DOMAIN=24

run() {
    echo "+ $*"
    "$@"
}

# once PATTERN CHECK... -- COMMAND...: run "system COMMAND" unless "system CHECK" prints PATTERN.
once() {
    local pattern="$1" check=() out
    shift
    while [ "$1" != "--" ]; do check+=("$1"); shift; done
    shift
    out=$(system "${check[@]}" 2>/dev/null || true)
    if grep -qE -- "$pattern" <<<"$out"; then
        echo "= skip, already there: system $*"
    else
        run system "$@"
    fi
}

if [[ "$FH_NIC" == "<"* ]]; then
    echo "Set FH_NIC at the top of this script first." >&2
    exit 1
fi

# shellcheck source=/dev/null
source /etc/platform/openrc

host=$(system host-show "$WORKER")
if ! grep -qE '\| administrative +\| locked +\|' <<<"$host"; then
    echo "$WORKER must be locked. Run: system host-lock $WORKER" >&2
    exit 1
fi

# Platform network
once '\| *mgmt0 *\| *cluster-host *\|' interface-network-list "$WORKER" -- \
    interface-network-assign "$WORKER" mgmt0 cluster-host

# Fronthaul SR-IOV: one VF bound to vfio-pci on its own data network
once "\\| *$FH_DATANET *\\|" datanetwork-list -- datanetwork-add "$FH_DATANET" vlan
run system host-if-modify -m "$FH_MTU" -c pci-sriov -N "$FH_NUM_VFS" "$WORKER" "$FH_NIC"
once "\\| *$FH_VF_IF *\\|" host-if-list -a "$WORKER" -- \
    host-if-add -c pci-sriov "$WORKER" "$FH_VF_IF" vf "$FH_NIC" -N 1 --vf-driver=vfio
once "\\| *$FH_VF_IF *\\| *$FH_DATANET *\\|" interface-datanetwork-list "$WORKER" -- \
    interface-datanetwork-assign "$WORKER" "$FH_VF_IF" "$FH_DATANET"

# Labels
for label in dpdk=enabled kube-topology-mgr-policy=restricted sriovdp=enabled sriovdp-vhostnet=enabled; do
    once "\\| *${label%%=*} *\\| *${label#*=} *\\|" host-label-list "$WORKER" -- host-label-assign "$WORKER" "$label"
done

# Low-latency kernel
run system host-kernel-modify "$WORKER" lowlatency

# CPU roles: the isolated cores are on the NUMA node of the fronthaul NIC
run system host-cpu-modify -f platform -p0 "$PLATFORM_CORES_P0" "$WORKER"
run system host-cpu-modify -f platform -p1 "$PLATFORM_CORES_P1" "$WORKER"
run system host-cpu-modify -f application-isolated -p1 "$ISOLATED_CORES_P1" "$WORKER"

# 1G hugepages per NUMA node
run system host-memory-modify -f application -1G "$HUGEPAGES_1G_P0" "$WORKER" 0
run system host-memory-modify -f application -1G "$HUGEPAGES_1G_P1" "$WORKER" 1

# PTP: ptp4l on the fronthaul port, phc2sys sets the system clock from the NIC clock
once '\| *ptp-fh *\|' ptp-instance-list -- ptp-instance-add ptp-fh ptp4l
for param in slaveOnly=1 domainNumber="$PTP_DOMAIN" summary_interval=0 logging_level=6 tx_timestamp_timeout=50; do
    once "$param" ptp-instance-show ptp-fh -- ptp-instance-parameter-add ptp-fh "$param"
done
once '\| *ptp-fh-iface *\|' ptp-interface-list -- ptp-interface-add ptp-fh-iface ptp-fh
once 'delay_mechanism=E2E' ptp-interface-show ptp-fh-iface -- ptp-interface-parameter-add ptp-fh-iface delay_mechanism=E2E
once "$WORKER/$FH_NIC" ptp-interface-show ptp-fh-iface -- host-if-ptp-assign "$WORKER" "$FH_NIC" ptp-fh-iface
once '\| *phc-fh *\|' ptp-instance-list -- ptp-instance-add phc-fh phc2sys
for param in 'cmdline_opts=-a -r -r' domainNumber="$PTP_DOMAIN" uds_address=/var/run/ptp4l-ptp-fh; do
    once "$param" ptp-instance-show phc-fh -- ptp-instance-parameter-add phc-fh "$param"
done
for instance in ptp-fh phc-fh; do
    once "\\| *$instance *\\|" host-ptp-instance-list "$WORKER" -- host-ptp-instance-assign "$WORKER" "$instance"
done
run system host-update "$WORKER" clock_synchronization=ptp
run system ptp-instance-apply

echo "Done. Check the configuration, then run: system host-unlock $WORKER"
