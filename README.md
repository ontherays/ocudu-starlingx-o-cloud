# ocudu-starlingx-o-cloud

A guide, Helm charts and host files to run the OCUDU 5G gNB with an O-RAN split 7.2x radio unit on a StarlingX cluster.

## Scope

- A procedure from bare servers to a phone that has an IP address and passes ping and iperf3.
- Two deploy forms: the monolithic gNB first, then a CU pod and a DU pod.
- Helm charts for the public OCUDU images, with the settings that the fronthaul needs.
- Host scripts and systemd units that keep the setup after a reboot.
- M-plane templates for the radio unit, and an optional Open5GS core.

Not included: a 5G core for production, a radio planning method, performance tuning, and support for hardware other than the tested models. Another CPU, NIC or RU needs the changes that the guides name.

## Architecture

![System architecture: phone, RU, fronthaul switch, StarlingX worker-0 with the E810 NIC and the OCUDU DU and CU, and the 5G core, with their interfaces](docs/images/system-architecture.png)

The picture shows logical links. In the tested setup, N2 and N3 use the management network of the worker.

| Interface | Between | Purpose |
|---|---|---|
| Uu | Phone and RU | Radio link in band n78 |
| C-plane and U-plane | DU (or gNB) and RU, through the fronthaul switch | Control messages and radio data of the fronthaul, on the fronthaul VLAN |
| S-plane | PTP grandmaster, fronthaul NIC and RU, through the fronthaul switch | One time base for the worker and the RU, with PTP |
| M-plane | M-plane host and RU | NETCONF configuration of the RU ([06](docs/06-radio-unit.md)) |
| F1 | DU and CU | Split between the DU and the CU. In the monolithic gNB, F1 stays inside the pod |
| N2 | CU (or gNB) and AMF | NGAP signalling over SCTP port 38412 |
| N3 | CU (or gNB) and UPF | User data, GTP-U over UDP port 2152 |
| N6 | UPF and data network | Phone traffic to the internet or to another data network |

The editable source is [docs/images/system-architecture.pptx](docs/images/system-architecture.pptx).

## Requirements

| Area | Requirement | Details |
|---|---|---|
| Hardware | A KVM host, a bare-metal worker with an Intel E810 NIC, a fronthaul switch and a PTP grandmaster | [01](docs/01-hardware-and-bios.md) |
| Software | The StarlingX 11.0 ISO and the StarlingX `virtual-deployment` scripts | [02](docs/02-kvm-host-and-bridges.md) |
| 5G core | A running core with an AMF, an SMF and a UPF for PLMN 00101 | [07](docs/07-core-network.md) |
| Radio unit | An O-RAN split 7.2x RU for band n78 with a NETCONF M-plane | [06](docs/06-radio-unit.md) |
| SIM and phone | A 5G standalone phone with band n78, and a SIM with known IMSI, K and OPc | [11](docs/11-attach-and-data-test.md) |

## Tested with

This guide is for StarlingX 11.0 and follows the 11.0 documentation, but the tested system ran its configuration on StarlingX 10.0. Nobody has run the full guide on 11.0 yet. The table lists the versions of the tested system.

| Component | Version or model |
|---|---|
| StarlingX | 10.0 (24.09) |
| KVM host OS | CentOS Stream 9 |
| Kubernetes | v1.29.2 |
| Worker kernel | 6.6.0-1-rt |
| OCUDU | commit 690d1c25fc |
| Worker CPU | 2x Intel Xeon Gold 6326 (16 cores each, HT off) |
| Fronthaul NIC | Intel E810 |
| Radio unit | Pegatron PR1450-78E |
| 5G core | Open5GS v2.8.0 |

On 2026-12-29, the tested system ran the charts of this repository with the public images, tag `ubuntu-24.04-avx2-20261113_690d1c25-stable`, on StarlingX 10.0. It ran each deployment one time: the monolithic gNB (`gnb-dpdk`), and the CU and DU pair (`cu`, `du-dpdk`). In both runs, the phone attached, `ping` had 0% packet loss, and `iperf3` ended with `iperf Done.` in both directions.

The ping and iperf3 results are in [test results](docs/test-results.md).

## Install order

| Guide | Goal | End check |
|---|---|---|
| [01. Hardware and BIOS](docs/01-hardware-and-bios.md) | Servers, cables and BIOS ready | BIOS table applied |
| [02. KVM host and bridges](docs/02-kvm-host-and-bridges.md) | Bridges and controller VMs | stxbr1 to stxbr4 up, controller-0 running |
| [03. StarlingX controllers](docs/03-starlingx-controllers.md) | Duplex controllers | Both controllers available |
| [04. Worker node](docs/04-worker-node.md) | Worker with SR-IOV, isolated cores and hugepages | worker-0 available, resources allocatable |
| [05. PTP timing](docs/05-ptp-timing.md) | Worker locked to the grandmaster | `master_offset` of a few ns |
| [06. Radio unit](docs/06-radio-unit.md) | RU carriers configured | Carriers `ACTIVE` and `READY` |
| [07. Core network](docs/07-core-network.md) | Core requirements met | AMF on SCTP port 38412 |
| [08. Choose the image](docs/08-choose-image.md) | Image tag for the CPU | Tag chosen |
| [09. Cluster and host preparation](docs/09-cluster-and-host-preparation.md) | Namespace, NADs, worker files, values files | `helm lint` passes, no example value left |
| [10. Deploy the monolithic gNB](docs/10-deploy-monolithic.md) | Cell on air | `Connected to AMF` line in the log |
| [11. Attach and data test](docs/11-attach-and-data-test.md) | Phone with data | ping and iperf3 pass |
| [12. Deploy the CU and DU, and clean up](docs/12-deploy-cu-du-and-cleanup.md) | CU and DU pair | F1 Setup complete, test 11 passes |

Optional: [Open5GS from scratch](docs/optional-open5gs-from-scratch.md) installs a core on a new server.

## Quick start

If your cluster and worker are ready (guides 01 to 09), these commands deploy the monolithic gNB.

```bash
# On controller-0, as sysadmin, after: source /etc/platform/openrc
# Get the files. Without internet access, copy the folder from another host with scp -r.
git clone https://github.com/ontherays/ocudu-starlingx-o-cloud.git
cd ocudu-starlingx-o-cloud
# Copy the example values, then set your site values in the copy (docs/find-your-values.md).
cp example-values/gnb-values.yaml gnb-values-private.yaml
# Expected: "1 chart(s) linted, 0 chart(s) failed".
helm lint charts/ocudu-gnb -f gnb-values-private.yaml
# Expected: "STATUS: deployed".
helm upgrade --install ocudu-gnb charts/ocudu-gnb -n <NAMESPACE> -f gnb-values-private.yaml
```

## Layout

| Path | Content |
|---|---|
| [docs/](docs/01-hardware-and-bios.md) | The guides above, and [find-your-values](docs/find-your-values.md), [troubleshooting](docs/troubleshooting.md), [recovery after a reboot](docs/recovery-after-reboot.md), [test results](docs/test-results.md), [glossary](docs/glossary.md) |
| [charts/](charts/README.md) | [ocudu-gnb](charts/ocudu-gnb/README.md), [ocudu-cu](charts/ocudu-cu/README.md), [ocudu-du](charts/ocudu-du/README.md). Upstream changelogs: [gnb](charts/ocudu-gnb/CHANGELOG.md), [cu](charts/ocudu-cu/CHANGELOG.md), [du](charts/ocudu-du/CHANGELOG.md) |
| [host-setup/](host-setup/README.md) | Scripts and units for the KVM host, the controller and the worker |
| [kubernetes/](kubernetes/README.md) | The namespace and the two NADs |
| [example-values/](example-values/README.md) | Filled examples of each site file, and [expected logs](example-values/expected-logs.md) |
| [open5gs/](open5gs/README.md) | Configuration, units and subscriber script for the optional core |
| [radio-unit/](radio-unit/README.md) | M-plane templates and their check script |
| [tests/](tests/README.md) | The chart check script |

## Problems

Start with [troubleshooting](docs/troubleshooting.md). If it does not solve the problem, open an issue on the [issues page](https://github.com/ontherays/ocudu-starlingx-o-cloud/issues). Give the StarlingX version, the chart version, the image tag and the log lines that differ from [expected-logs.md](example-values/expected-logs.md). Remove all site values, keys and passwords from the logs first. [CHANGELOG.md](CHANGELOG.md) lists the versions.

## Licence and credits

This repository is under the Apache License, Version 2.0 ([LICENSE](LICENSE)), with two exceptions that [NOTICE](NOTICE) describes:

- The charts come from the [OCUDU Helm charts project](https://gitlab.com/ocudu/ocudu_elements/ocudu_helm) of Software Radio Systems Limited, under BSD-3-Clause-Open-MPI.
- `open5gs/all_open5gs.yaml` comes from the [Open5GS](https://github.com/open5gs/open5gs) sample configuration, under AGPL-3.0-or-later.

The gNB software is [OCUDU](https://gitlab.com/ocudu/ocudu). The cloud platform is [StarlingX](https://docs.starlingx.io/r/stx.11.0/). The optional core is [Open5GS](https://open5gs.org).
