# ocudu-gnb

This chart deploys the monolithic OCUDU gNB (CU and DU in one pod) with DPDK on a fronthaul VF. Chart version 3.9.2. [10](../../docs/10-deploy-monolithic.md) installs it.

| Item | Value |
|---|---|
| Image | `registry.gitlab.com/ocudu/ocudu/images/gnb-dpdk`, tag from [08](../../docs/08-choose-image.md) |
| Worker resources | 1 `intel.com/pci_sriov_net_fronthaul`, 15 `windriver.com/isolcpus`, 16Gi of memory, 10Gi of 1G hugepages |
| Pod networks | `ocudu-core-net` with `<GNB_CORE_IP>`, through the Multus annotation in `podAnnotations` |
| Pod label | `restart-on-reboot: "true"`, through `extraLabels` |
| Security | Privileged container |
| Host folder | `/mnt/gnb-runtime` |

At start, the entrypoint script does these things:

- It writes the VF address from the device plugin into `network_interface`. It does not change the `-a` address in `hal.eal_args`.
- It writes the CPU list of the pod into `hal.eal_args`.
- It keeps `du_mac_addr` when `sriovConfig.keepDuMac` is true.
- It keeps the configured addresses when `network.skipIpInjection` is true.

Set these placeholders: `<WORKER>`, `<GNB_CORE_IP>`, `<CORE_PREFIX_LEN>`, `<GNB_ID>`, `<VF_PCI_ADDRESS>`, `<TIMING_CPU>`, `<AMF_IP>`, `<RU_MAC>`, `<DU_MAC>` and `<VLAN_ID>`. [example-values/gnb-values.yaml](../../example-values/gnb-values.yaml) shows each one with an example value.
