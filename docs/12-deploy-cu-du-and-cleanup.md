# 12. Deploy the CU and DU, and clean up

## 1. Goal

Replace the monolithic gNB with a CU pod and a DU pod on the same worker, and run the attach and data test again. At the end, remove the releases.

## 2. Before you start

- The monolithic gNB passed [11](11-attach-and-data-test.md).
- `cu-values-private.yaml` and `du-values-private.yaml` hold your site values, and `helm lint` passes ([09](09-cluster-and-host-preparation.md)).
- The NAD `ocudu-f1-net` exists ([09](09-cluster-and-host-preparation.md)).

The CU and the DU use the same `<GNB_ID>`. The CU connects to the AMF over N2. The DU connects to the CU over F1 on the bridge `ocudu-f1-br`, so both pods must run on `<WORKER>`. The DU uses the same VF, isolated cores and RU as the monolithic gNB.

| Pod | Chart | Networks | Worker resources |
|---|---|---|---|
| CU | [ocudu-cu](../charts/ocudu-cu/README.md) | `ocudu-core-net` (`<CU_CORE_IP>`), `ocudu-f1-net` (`<CU_F1_IP>`) | 4 CPUs and 4Gi of memory, no VF |
| DU | [ocudu-du](../charts/ocudu-du/README.md) | `ocudu-f1-net` (`<DU_F1_IP>`) | 1 VF, 15 isolated cores, 10Gi of hugepages |

```mermaid
sequenceDiagram
    participant DU as DU pod
    participant CU as CU pod
    participant AMF as AMF
    participant RU as RU
    CU->>AMF: NG Setup Request over SCTP port 38412
    AMF->>CU: NG Setup Response
    Note over CU: E1 Setup between CU-CP and CU-UP, inside the CU pod
    DU->>CU: F1 Setup Request on the F1 network
    CU->>DU: F1 Setup Response
    DU->>RU: Downlink C-plane and U-plane on VLAN VLAN_ID
    RU->>DU: Uplink U-plane to DU_MAC
```

## 3. Steps

1. Remove the monolithic gNB. The VF and the isolated cores become free only after its pod ends.

   ```bash
   # On controller-0, as sysadmin, after: source /etc/platform/openrc
   # Expected: release "ocudu-gnb" uninstalled
   helm uninstall ocudu-gnb -n <NAMESPACE>
   # Repeat until the pod is gone. Expected: "No resources found in <NAMESPACE> namespace."
   kubectl get pods -n <NAMESPACE>
   ```

2. Install the CU first, because the DU connects to it.

   ```bash
   # On controller-0, as sysadmin, in the folder of this repository.
   # Expected: "STATUS: deployed".
   helm upgrade --install ocudu-cu charts/ocudu-cu -n <NAMESPACE> -f cu-values-private.yaml
   # Expected: the CU pod is 1/1 Running on worker-0. The readiness probe starts 15 seconds after the container.
   kubectl get pods -n <NAMESPACE> -o wide
   ```

3. Check N2 and E1 in the CU log.

   ```bash
   # On controller-0, as sysadmin.
   CU=$(kubectl get pods -n <NAMESPACE> --no-headers -o custom-columns=:metadata.name | grep ocudu-cu)
   # Expected: "Connected to AMF", "NG Setup Procedure" finished successfully, and "E1AP CU-UP Setup Procedure" finalized.
   kubectl logs -n <NAMESPACE> $CU | grep -E "Connected to AMF|NG Setup|E1Setup|E1AP CU-UP Setup"
   ```

4. Install the DU.

   ```bash
   # On controller-0, as sysadmin, in the folder of this repository.
   # Expected: "STATUS: deployed".
   helm upgrade --install ocudu-du charts/ocudu-du -n <NAMESPACE> -f du-values-private.yaml
   # Expected: the DU pod is 1/1 Running on worker-0 within about 15 seconds.
   kubectl get pods -n <NAMESPACE> -o wide
   ```

5. Check the VF, the DU MAC and the CPU set in the DU log.

   ```bash
   # On controller-0, as sysadmin.
   DU=$(kubectl get pods -n <NAMESPACE> --no-headers -o custom-columns=:metadata.name | grep ocudu-du)
   # Expected: KEEP_DU_MAC true, the isolated CPU list, your VF address, and "keeping configured du_mac_addr".
   kubectl logs -n <NAMESPACE> $DU | grep -iE "KEEP_DU_MAC|Detected CPU set|Set network_interface|keeping configured du_mac_addr"
   ```

6. Check F1, the cell and the fronthaul timing.

   ```bash
   # On controller-0, as sysadmin.
   # Expected: "F1 Setup: Procedure completed successfully.", the Cell line at 3750 MHz and "==== DU started ===".
   kubectl logs -n <NAMESPACE> $DU | grep -iE "F1 Setup|Cell pci=|DU started"
   # Expected: no "dropped late" line later than about 40 ms after the start.
   kubectl logs -n <NAMESPACE> $DU | grep -i "dropped late" | tail -10
   # Expected: "Rx PDU du=0 tid=0: F1SetupRequest" and "Tx PDU du=0 tid=0: F1SetupResponse".
   kubectl logs -n <NAMESPACE> $CU | grep -E "F1SetupRequest|F1SetupResponse"
   ```

7. Run the attach and data test of [11](11-attach-and-data-test.md) again.
8. Remove the pair when you finish: the DU first, then the CU.

   ```bash
   # On controller-0, as sysadmin.
   # Expected: one "uninstalled" line for each release.
   helm uninstall ocudu-du -n <NAMESPACE>
   helm uninstall ocudu-cu -n <NAMESPACE>
   # Repeat until the pods are gone. Expected: "No resources found in <NAMESPACE> namespace."
   kubectl get pods -n <NAMESPACE>
   ```

Keep the namespace and the two NADs. The next deploy uses them again. `helm uninstall` does not stop the RU carriers. To stop the radio transmission, do step 7 of [06](06-radio-unit.md).

## 4. Check

- The CU log shows the N2, NG Setup, E1 and F1 lines.
- The DU log shows `keeping configured du_mac_addr`, the F1 line, the Cell line and `==== DU started ===`.
- The phone passes [11](11-attach-and-data-test.md) with the CU and DU pair.

## 5. If it fails

| Symptom | First check | Details |
|---|---|---|
| No F1 Setup in the DU log | Both pods run on the same worker, and the F1 addresses match | [troubleshooting](troubleshooting.md#no-f1-setup) |
| The CU has no N2 line | The route from the CU pod to the AMF | [troubleshooting](troubleshooting.md#no-n2-connection) |
| The DU log shows `Set du_mac_addr to:` | `sriovConfig.keepDuMac` in your DU values | [troubleshooting](troubleshooting.md#the-du-mac-changes) |

## 6. Next

After a reboot of a host, use [Recovery after a reboot](recovery-after-reboot.md).
