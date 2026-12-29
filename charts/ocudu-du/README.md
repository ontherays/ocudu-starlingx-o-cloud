# ocudu-du

This chart deploys the OCUDU DU with DPDK on a fronthaul VF. Chart version 1.6.0. [12](../../docs/12-deploy-cu-du-and-cleanup.md) installs it after the CU.

| Item | Value |
|---|---|
| Image | `registry.gitlab.com/ocudu/ocudu/images/du-dpdk`, tag from [08](../../docs/08-choose-image.md) |
| Worker resources | 1 `intel.com/pci_sriov_net_fronthaul`, 15 `windriver.com/isolcpus`, 16Gi of memory, 10Gi of 1G hugepages |
| Pod network | `ocudu-f1-net` with `<DU_F1_IP>` (F1) |
| Pod label | `restart-on-reboot: "true"`, through `extraLabels` |
| Security | Not privileged. The container adds the capabilities `SYS_NICE`, `IPC_LOCK` and `PERFMON` |
| Host folder | `/mnt/debugging-logs` |

At start, the entrypoint script writes the VF address into `network_interface` and the CPU list of the pod into `hal.eal_args`. It does not change the `-a` address in `hal.eal_args`. It keeps `du_mac_addr` when `sriovConfig.keepDuMac` is true.

Set these placeholders: `<WORKER>`, `<DU_F1_IP>`, `<F1_PREFIX_LEN>`, `<CU_F1_IP>`, `<GNB_ID>`, `<VF_PCI_ADDRESS>`, `<TIMING_CPU>`, `<RU_MAC>`, `<DU_MAC>` and `<VLAN_ID>`. [example-values/du-values.yaml](../../example-values/du-values.yaml) shows each one with an example value.
