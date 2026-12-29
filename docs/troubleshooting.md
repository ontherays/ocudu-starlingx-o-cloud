# Troubleshooting

Each section gives a symptom, the checks in order, and the fix. The commands run on controller-0 as sysadmin after `source /etc/platform/openrc`, unless the section names another host. `$POD` is the gNB pod name from [10](10-deploy-monolithic.md). `$CU` and `$DU` are the CU and DU pod names from [12](12-deploy-cu-du-and-cleanup.md). Use the name of the pod with the fault. [expected-logs.md](../example-values/expected-logs.md) shows the log lines of a good run.

## Pod stays Pending

A gNB or DU pod needs 15 `windriver.com/isolcpus`, 10Gi of 1G hugepages and the VF resource `intel.com/pci_sriov_net_fronthaul`. Another gNB or DU pod on the worker takes all of them.

```bash
# Expected: no other gNB, CU or DU pod.
kubectl get pods -A | grep -iE "gnb|ocudu"
# Expected: windriver.com/isolcpus 15, hugepages-1Gi 60Gi and intel.com/pci_sriov_net_fronthaul 1.
kubectl describe node <WORKER> | grep -A10 Allocatable
# The Events part names the resource that is missing.
kubectl describe pod -n <NAMESPACE> $POD
```

If the node shows no VF resource, check the SR-IOV configuration of the worker ([04](04-worker-node.md)).

## Image pull fails

The pod shows `ErrImagePull` or `ImagePullBackOff`.

1. Read the pull error in the events of the pod.

   ```bash
   # Expected: an event that names the image and the reason of the failure.
   kubectl describe pod -n <NAMESPACE> $POD
   ```

2. Check that the tag in your values file exists in the [OCUDU container registry](https://gitlab.com/ocudu/ocudu/container_registry) ([08](08-choose-image.md)).
3. If worker-0 cannot reach `registry.gitlab.com`, use the StarlingX local registry ([09](09-cluster-and-host-preparation.md)).

## The pod stops at start

| Log line | Cause | Fix |
|---|---|---|
| `EAL: Cannot open /dev/vfio/<n>: Permission denied` | The VFIO udev rule is missing on the worker | [09](09-cluster-and-host-preparation.md), step 5 |
| `mktemp: ... Permission denied` | The host folders are missing or not writable | [09](09-cluster-and-host-preparation.md), step 6 |

## No N2 connection

The cell starts, but the log never shows `N2: Connection to AMF on <AMF_IP>:38412 completed`.

1. Check that the NAD exists.

   ```bash
   # Expected: one line with ocudu-core-net and its age.
   kubectl get net-attach-def ocudu-core-net -n <NAMESPACE>
   ```

2. Check the route from the pod to the AMF.

   ```bash
   # Expected: a route through the core network interface of the pod, with the pod core address as "src".
   kubectl exec -n <NAMESPACE> $POD -- ip route get <AMF_IP>
   ```

3. If the AMF is in another subnet, add the route to the NAD ([nad-core-net.yaml](../kubernetes/nad-core-net.yaml)).
4. Check `cu_cp.amf.addr` (gNB) or `cu_cp.amf.addrs` (CU), and the bind address, in your values file.
5. Check that the AMF listens ([07](07-core-network.md), section 4).

## Late fronthaul messages

A few `dropped late` lines in the first tens of milliseconds after the start are normal. Lines that continue after that are a fault.

1. Check that worker-0 runs the low-latency kernel: `system host-kernel-show <WORKER>`.
2. Check that the pod got its 15 isolated CPUs. The DU log line `Detected CPU set from cgroup` lists them.
3. Check that no other workload uses those CPUs.
4. Check the PTP lock of the worker ([05](05-ptp-timing.md)) and of the RU ([06](06-radio-unit.md)).

## The DU MAC changes

The RU sends uplink frames to the DU MAC that it has. The entrypoint of the charts can replace `du_mac_addr` with the MAC of the VF. Then the DU listens on another MAC and drops each uplink frame.

1. Check that the log shows `[INFO] KEEP_DU_MAC: true` and `keeping configured du_mac_addr`.
2. If the log shows `set MAC:` (gNB) or `Set du_mac_addr to:` (DU), set `sriovConfig.keepDuMac: true` in your values file.
3. Install the chart again.

## Phone does not attach

The cell is up, but the phone does not see it or does not complete the attach. Check these items in this order.

1. VF trust and spoof check. A reboot or an unlock of the worker clears them, and `fh-vf-trust.service` sets them again.

   ```bash
   # On worker-0, as sysadmin.
   # Expected: active
   systemctl is-active fh-vf-trust.service
   # Expected: the fronthaul VF line shows "spoof checking off" and "trust on".
   ip -d link show <FH_NIC> | grep -E "^ +vf "
   ```

2. The pod log shows `SR-IOV devices detected` and a `Cell pci=` line.
3. The pod log shows `keeping configured du_mac_addr` ([the DU MAC changes](#the-du-mac-changes)).
4. `vlan_tag_cp` and `vlan_tag_up` are `<VLAN_ID>`, and `ru_mac_addr` is `<RU_MAC>`. `radio-unit/render-and-check.sh` compares them with the RU files.
5. The RU carriers are `ACTIVE` and `READY` ([06](06-radio-unit.md)).
6. The phone is out of flight mode. Turn flight mode on and off again.

## Registration without a session

The core shows `Registration complete`, but the phone gets no address.

1. Check that the subscriber has DNN `internet` and slice SST 1 ([07](07-core-network.md)).
2. Check that the APN of the phone is `internet`.
3. Read the SMF log of the core for the session request of the phone.

## No ping to the phone

The phone has an address in 10.45.0.0/16, but `ping` from the core host fails.

```bash
# On the core host, for Open5GS.
# Expected: ogstun with 10.45.0.1/16.
ip -br addr show ogstun
# Expected: 1
cat /proc/sys/net/ipv4/ip_forward
# Expected: the two FORWARD rules and the MASQUERADE rule for 10.45.0.0/16.
iptables -S FORWARD | grep 10.45
iptables -t nat -S POSTROUTING | grep 10.45
# Expected: GTP-U packets in both directions between the UPF and the pod core address.
tcpdump -ni <CORE_HOST_NIC> -c 6 'udp port 2152'
```

If a rule is missing, check `n6-forwarding.service` ([optional Open5GS guide](optional-open5gs-from-scratch.md)).

## No F1 Setup

The DU log does not show `F1 Setup: Procedure completed successfully.`.

1. Check that the CU pod and the DU pod run on the same worker: `kubectl get pods -n <NAMESPACE> -o wide`.
2. Check that `ocudu-f1-net` exists: `kubectl get net-attach-def -n <NAMESPACE>`.
3. Check the F1 addresses. The CU binds to `<CU_F1_IP>`. The DU binds to `<DU_F1_IP>` and connects to `<CU_F1_IP>`.
4. Check the route from the DU pod to the CU.

   ```bash
   # Expected: a route through the F1 interface of the DU pod.
   kubectl exec -n <NAMESPACE> $DU -- ip route get <CU_F1_IP>
   ```

5. Install the CU before the DU ([12](12-deploy-cu-du-and-cleanup.md)).

## Report a problem

If this page does not solve the problem, open an issue in this repository. Give the StarlingX version, the chart version, the image tag, and the log lines that differ from [expected-logs.md](../example-values/expected-logs.md). Remove all site values, keys and passwords before you post a log.
