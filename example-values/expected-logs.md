# Expected logs

These are the log lines of a good run on the tested system. The example values of this folder replace the site values in them: VF `0000:3b:02.0`, SR-IOV resource `intel.com/pci_sriov_net_fronthaul` and gNB `192.168.204.120`. The lines that the chart entrypoint writes start with the date and time, for example `[2026-10-21 08:29:39]`. This page leaves out the time stamp.

## Monolithic gNB

Command: `kubectl logs -n <NAMESPACE> $POD` ([10](../docs/10-deploy-monolithic.md)).

```text
[INFO] KEEP_DU_MAC: true
[INFO] Using SR-IOV resource: intel.com/pci_sriov_net_fronthaul (env: PCIDEVICE_INTEL_COM_PCI_SRIOV_NET_FRONTHAUL)
[INFO] SR-IOV devices detected: 0000:3b:02.0
[INFO] Setting network_interface to: 0000:3b:02.0
[INFO] For BDF 0000:3b:02.0, keeping configured du_mac_addr
Cell pci=1, bw=100 MHz, 4T4R, dl_arfcn=650000 (n78), dl_freq=3750 MHz, dl_ssb_arfcn=647328, ul_freq=3750 MHz
Connected to AMF. Supported PLMNs: 00101
==== gNB started ===
```

A few `dropped late` lines in the first 60 ms after `==== gNB started ===` are normal. On the tested system, eight lines came within 57 ms of the start, and no line came after them.

## CU

Command: `kubectl logs -n <NAMESPACE> $CU` ([12](../docs/12-deploy-cu-du-and-cleanup.md)).

```text
[NGAP    ] [I] "NG Setup Procedure" started...
[NGAP    ] [I] Tx PDU: NGSetupRequest
Connected to AMF. Supported PLMNs: 00101
[NGAP    ] [I] Rx PDU: NGSetupResponse
[NGAP    ] [I] "NG Setup Procedure" finished successfully
[CU-UP-E1] [I] e1=0: Tx PDU tid=0 GNB-CU-UP-E1SetupRequest
[CU-CP-E1] [I] Rx PDU tid=0: GNB-CU-UP-E1SetupRequest
[CU-CP-E1] [I] Tx PDU tid=0: GNB-CU-UP-E1SetupResponse
[CU-UP-E1] [I] e1=0: Rx PDU tid=0 GNB-CU-UP-E1SetupResponse
[CU-UP-E1] [I] e1=0: "E1AP CU-UP Setup Procedure" finalized
```

After the DU starts:

```text
[CU-CP-F1] [I] Rx PDU du=0 tid=0: F1SetupRequest
[CU-CP-F1] [I] Tx PDU du=0 tid=0: F1SetupResponse
```

## DU

Command: `kubectl logs -n <NAMESPACE> $DU` ([12](../docs/12-deploy-cu-du-and-cleanup.md)).

```text
[INFO] KEEP_DU_MAC: true
[INFO] Detected CPU set from cgroup: 3,5,7,9,11,13,15,17,19,21,23,25,27,29,31
[INFO] Set network_interface to: 0000:3b:02.0
[INFO] For BDF 0000:3b:02.0, keeping configured du_mac_addr
Cell pci=1, bw=100 MHz, 4T4R, dl_arfcn=650000 (n78), dl_freq=3750 MHz, dl_ssb_arfcn=647328, ul_freq=3750 MHz
[DU-F1   ] [I] F1 Setup: Sending F1 Setup Request to CU-CP...
[DU-F1   ] [I] F1 Setup: Procedure completed successfully.
==== DU started ===
```

On the tested system, five `dropped late` lines came within 37 ms of the DU start, and no line came after them. If the log shows `Set du_mac_addr to:` with another MAC instead of the `keeping` line, `keepDuMac` is not in effect.

## 5G core (Open5GS)

Files: `/var/log/open5gs/amfd.log` and `/var/log/open5gs/smfd.log` on the core host ([11](../docs/11-attach-and-data-test.md)).

When the gNB or the CU connects:

```text
gNB-N2 accepted[192.168.204.120]:<port> in ng-path module
[Added] Number of gNBs is now 1
```

When the phone attaches:

```text
[imsi-<IMSI>] Registration complete
TAC[1] CellID[<CELL_ID>]
UE SUPI[imsi-<IMSI>] DNN[internet] IPv4[<UE_IP>]
```

`<UE_IP>` is an address from 10.45.0.0/16. It is not always 10.45.0.2, the first address after the gateway 10.45.0.1. The SMF to UPF link shows `PFCP associated [127.0.0.7]:8805` in `smfd.log`.

## RU readback

Commands: the `get` and `get-config` commands of [06](../docs/06-radio-unit.md), step 6.

```text
<sync-state>LOCKED</sync-state>
<vlan-id>10</vlan-id>
<o-du-mac-address>00:00:5e:00:53:02</o-du-mac-address>
<active>ACTIVE</active>
<state>READY</state>
```

The RU returns `<active>` and `<state>` one time for each TX carrier and each RX carrier.
