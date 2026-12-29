# Example values

Filled examples of every site file. The addresses come from the documentation ranges of RFC 5737, and the MAC addresses from the documentation range of RFC 7042. The core addresses are in the free part of the StarlingX default management subnet 192.168.204.0/24. Do not use them on a real network. [tests/check-charts.sh](../tests/check-charts.sh) renders the charts with these files.

All files use the tested radio profile:

| Item | Value |
|---|---|
| Band and frequency | n78, ARFCN 650000 (3750 MHz) |
| Channel bandwidth and SCS | 100 MHz, 30 kHz |
| Antennas | 4 TX and 4 RX (4T4R) |
| TDD pattern | 10 slots: 7 downlink, 2 uplink and 1 mixed |
| Cell | PCI 1, PLMN 00101, TAC 1 |

| File | Example for | Used in |
|---|---|---|
| [gnb-values.yaml](gnb-values.yaml) | Values of [ocudu-gnb](../charts/ocudu-gnb/README.md) | [10](../docs/10-deploy-monolithic.md) |
| [cu-values.yaml](cu-values.yaml) | Values of [ocudu-cu](../charts/ocudu-cu/README.md) | [12](../docs/12-deploy-cu-du-and-cleanup.md) |
| [du-values.yaml](du-values.yaml) | Values of [ocudu-du](../charts/ocudu-du/README.md) | [12](../docs/12-deploy-cu-du-and-cleanup.md) |
| [nad-core-net.yaml](nad-core-net.yaml) | A filled [kubernetes/nad-core-net.yaml](../kubernetes/nad-core-net.yaml), with a route example | [09](../docs/09-cluster-and-host-preparation.md) |
| [nad-f1-net.yaml](nad-f1-net.yaml) | A filled [kubernetes/nad-f1-net.yaml](../kubernetes/nad-f1-net.yaml) | [09](../docs/09-cluster-and-host-preparation.md) |
| [expected-logs.md](expected-logs.md) | The log lines of a good run | [10](../docs/10-deploy-monolithic.md) to [12](../docs/12-deploy-cu-du-and-cleanup.md) |

| Placeholder | Example value |
|---|---|
| `<WORKER>`, `<NAMESPACE>` | `worker-0`, `ocudu` |
| `<GNB_ID>` | `1` |
| `<VF_PCI_ADDRESS>`, `<TIMING_CPU>` | `0000:3b:02.0`, `3` |
| `<RU_MAC>`, `<DU_MAC>`, `<VLAN_ID>` | `00:00:5e:00:53:01`, `00:00:5e:00:53:02`, `10` |
| `<AMF_IP>`, `<GNB_CORE_IP>`, `<CU_CORE_IP>`, `<CORE_PREFIX_LEN>` | `192.168.204.110`, `192.168.204.120`, `192.168.204.121`, `24` |
| `<CU_F1_IP>`, `<DU_F1_IP>`, `<F1_PREFIX_LEN>` | `198.51.100.1`, `198.51.100.2`, `24` |
| `<CORE_NIC>` | `eno2` |

[find-your-values](../docs/find-your-values.md) tells you how to find the value of your site for each placeholder.
