# 10. Deploy the monolithic gNB

## 1. Goal

Deploy the monolithic gNB with the chart [ocudu-gnb](../charts/ocudu-gnb/README.md). At the end, the cell is on air at 3750 MHz and the gNB has an N2 connection to the AMF.

## 2. Before you start

- The namespace, the pod networks, the worker folders, the VFIO rule and the VF trust unit exist ([09](09-cluster-and-host-preparation.md)).
- `gnb-values-private.yaml` holds your site values, and `helm lint` passes ([09](09-cluster-and-host-preparation.md)).
- The RU carriers are `ACTIVE` and `READY` ([06](06-radio-unit.md)).
- The 5G core meets [07](07-core-network.md).

Only one cell can use the same RU and the same frequency. The gNB pod also takes all 15 isolated cores. Do not start the gNB while a CU and DU pair runs.

```mermaid
sequenceDiagram
    participant H as helm on controller-0
    participant K as Kubernetes
    participant G as gNB pod on worker-0
    participant RU as RU
    participant AMF as AMF
    H->>K: helm upgrade --install ocudu-gnb
    K->>G: Start the pod with 1 VF, 15 isolated CPUs and 10Gi of hugepages
    G->>G: The entrypoint writes the VF address and the CPU list, and keeps du_mac_addr
    G->>RU: Downlink C-plane and U-plane on VLAN VLAN_ID
    RU->>G: Uplink U-plane to DU_MAC
    G->>AMF: SCTP to port 38412, NG Setup Request
    AMF->>G: NG Setup Response
```

## 3. Steps

1. Make sure that no other gNB, CU or DU pod runs.

   ```bash
   # On controller-0, as sysadmin, after: source /etc/platform/openrc
   # Expected: no output.
   kubectl get pods -A --no-headers | grep -iE "gnb|ocudu"
   ```

2. Install the chart.

   ```bash
   # On controller-0, as sysadmin, in the folder of this repository.
   # Expected: "STATUS: deployed" and "REVISION: 1".
   helm upgrade --install ocudu-gnb charts/ocudu-gnb -n <NAMESPACE> -f gnb-values-private.yaml
   # Expected: one pod, 1/1 Running on worker-0, about 20 seconds after the image pull. The first pull takes longer.
   kubectl get pods -n <NAMESPACE> -o wide
   ```

3. Check that the pod uses the VF and keeps the DU MAC.

   ```bash
   # On controller-0, as sysadmin.
   POD=$(kubectl get pods -n <NAMESPACE> --no-headers -o custom-columns=:metadata.name | grep ocudu-gnb | head -1)
   # Expected: KEEP_DU_MAC true, the SR-IOV resource, your VF address, and "keeping configured du_mac_addr".
   kubectl logs -n <NAMESPACE> $POD | grep -iE "KEEP_DU_MAC|SR-IOV devices detected|Setting network_interface|keeping configured du_mac_addr"
   ```

4. Check the cell and the N2 connection.

   ```bash
   # On controller-0, as sysadmin.
   # Expected: the Cell line at 3750 MHz, "==== gNB started ===" and "N2: Connection to AMF on <AMF_IP>:38412 completed".
   kubectl logs -n <NAMESPACE> $POD | grep -iE "Cell pci=|==== gNB started|Connection to AMF"
   ```

5. Check the fronthaul timing.

   ```bash
   # On controller-0, as sysadmin.
   # Expected: no "dropped late" line later than about 60 ms after the start.
   kubectl logs -n <NAMESPACE> $POD | grep -i "dropped late" | tail -10
   ```

   A few `dropped late` lines in the first 60 ms are normal while the timing locks. [expected-logs.md](../example-values/expected-logs.md) shows each expected log line.

6. On the RU console, run `show radio console 0`. The fronthaul counters increase while the gNB runs.

## 4. Check

The deploy is correct when all of these are true:

- The pod is `1/1 Running` on worker-0.
- The log shows `keeping configured du_mac_addr`, the `Cell pci=1` line and the N2 line.
- No `dropped late` line comes after the first 60 ms.

## 5. If it fails

| Symptom | First check | Details |
|---|---|---|
| The pod stays `Pending` | `kubectl describe pod -n <NAMESPACE> $POD` | [troubleshooting](troubleshooting.md#pod-stays-pending) |
| The pod shows `ErrImagePull` or `ImagePullBackOff` | `kubectl describe pod -n <NAMESPACE> $POD` | [troubleshooting](troubleshooting.md#image-pull-fails) |
| No N2 line | The NAD and the AMF address | [troubleshooting](troubleshooting.md#no-n2-connection) |
| `dropped late` lines continue | The real-time kernel and the isolated CPUs | [troubleshooting](troubleshooting.md#late-fronthaul-messages) |
| The log shows `set MAC:` instead of `keeping configured du_mac_addr` | `sriovConfig.keepDuMac` in your values file | [troubleshooting](troubleshooting.md#the-du-mac-changes) |

## 6. Next

Connect the phone: [11. Attach and data test](11-attach-and-data-test.md).
