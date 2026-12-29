#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Configure the locked worker for the gNB: fronthaul SR-IOV, CPUs, hugepages, kernel and PTP.
# Run once on controller-0 as sysadmin, after the worker install and before its first unlock.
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

if [[ "$FH_NIC" == "<"* ]]; then
    echo "Set FH_NIC at the top of this script first." >&2
    exit 1
fi

# shellcheck source=/dev/null
source /etc/platform/openrc

if ! system host-show "$WORKER" | grep -qE '\| administrative +\| locked +\|'; then
    echo "$WORKER must be locked. Run: system host-lock $WORKER" >&2
    exit 1
fi

# Platform network
run system interface-network-assign "$WORKER" mgmt0 cluster-host

# Fronthaul SR-IOV: one VF bound to vfio-pci on its own data network
run system datanetwork-add "$FH_DATANET" vlan
run system host-if-modify -m "$FH_MTU" -c pci-sriov -N "$FH_NUM_VFS" "$WORKER" "$FH_NIC"
run system host-if-add -c pci-sriov "$WORKER" "$FH_VF_IF" vf "$FH_NIC" -N 1 --vf-driver=vfio
run system interface-datanetwork-assign "$WORKER" "$FH_VF_IF" "$FH_DATANET"

# Labels
run system host-label-assign "$WORKER" dpdk=enabled kube-topology-mgr-policy=restricted \
    sriovdp=enabled sriovdp-vhostnet=enabled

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
run system ptp-instance-add ptp-fh ptp4l
run system ptp-instance-parameter-add ptp-fh slaveOnly=1 domainNumber="$PTP_DOMAIN" \
    summary_interval=0 logging_level=6 tx_timestamp_timeout=50
run system ptp-interface-add ptp-fh-iface ptp-fh
run system ptp-interface-parameter-add ptp-fh-iface delay_mechanism=E2E
run system host-if-ptp-assign "$WORKER" "$FH_NIC" ptp-fh-iface
run system ptp-instance-add phc-fh phc2sys
run system ptp-instance-parameter-add phc-fh cmdline_opts='-a -r -r' \
    domainNumber="$PTP_DOMAIN" uds_address=/var/run/ptp4l-ptp-fh
run system host-ptp-instance-assign "$WORKER" ptp-fh
run system host-ptp-instance-assign "$WORKER" phc-fh
run system host-update "$WORKER" clock_synchronization=ptp
run system ptp-instance-apply

echo "Done. Check the configuration, then run: system host-unlock $WORKER"
