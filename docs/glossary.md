# Glossary

The guides use each term below with one meaning only.

| Term | Meaning |
|---|---|
| 5G core | The network functions that register the phone and carry its data: AMF, SMF, UPF and others |
| AMF | Access and Mobility Management Function. The 5G core function that the gNB or the CU connects to over N2 |
| APN | Access point name, the name that the phone uses for the data network. The guides use `internet`, the same value as the DNN |
| ARFCN | Absolute Radio Frequency Channel Number. `dl_arfcn` 650000 is 3750 MHz |
| BFP | Block floating point, the IQ compression method of the fronthaul |
| BIOS | The firmware settings of a server. In this guide, BIOS also means the UEFI setup menu |
| BMC | Baseboard management controller of a server, for remote console and power control |
| C-plane, U-plane | Control plane and user plane of the fronthaul. Both use the fronthaul VLAN |
| CNI | Container Network Interface. Multus, macvlan and bridge are CNI plugins |
| controller | A StarlingX controller host: controller-0 or controller-1. In this guide both are virtual machines on the KVM host |
| core host | The server that runs the 5G core |
| CU | Central unit. It holds the upper protocol layers and connects to the AMF and to the DU |
| DNN | Data network name. The guides use `internet` |
| DPDK | Data Plane Development Kit. The gNB and the DU use it to send and receive fronthaul frames |
| DU | Distributed unit. It holds the lower protocol layers and drives the RU over the fronthaul |
| E1 | The interface between the CU-CP and the CU-UP. In the CU pod of this guide, both are in the same pod |
| E810 | The Intel Ethernet 800 series NIC of the tested worker |
| EAL | Environment Abstraction Layer of DPDK. `hal.eal_args` sets its options |
| eAxC | Extended antenna-carrier identifier. It names one antenna stream on the fronthaul |
| F1 | The interface between the CU and the DU |
| fronthaul NIC | The Intel E810 port on the worker that carries the C-plane, the U-plane and PTP |
| gNB | The 5G base station. "Monolithic gNB" means CU and DU in one pod |
| GTP-U | GPRS Tunnelling Protocol for user data. N3 uses it on UDP port 2152 |
| HT | Hyper-Threading, two hardware threads per core |
| IMSI | International Mobile Subscriber Identity, the subscriber number on the SIM |
| ISO | The StarlingX install image file |
| K, OPc | Secret keys of the SIM. The 5G core must hold the same values |
| KVM host | The Linux server that runs the two controller virtual machines |
| LTS | Long-term support release of a Linux distribution |
| M-plane | Management plane of the RU, a NETCONF session on TCP port 830 |
| MAC | Medium access control address of an Ethernet port |
| N2, N3, N6 | Core interfaces: N2 is NGAP over SCTP port 38412, N3 is GTP-U over UDP port 2152, N6 leads from the UPF to a data network |
| NAD | NetworkAttachmentDefinition, a Kubernetes object that adds a network interface to a pod through Multus |
| NETCONF | The network configuration protocol of the RU M-plane |
| NG Setup | The first N2 procedure between the gNB or the CU and the AMF |
| NTP | Network Time Protocol. The controllers use it. The worker uses PTP |
| NUMA | Non-uniform memory access. Each CPU socket is one NUMA node with its own memory and PCI devices |
| O-Cloud | The O-RAN cloud platform that hosts the RAN functions. In this guide, it is the StarlingX cluster: two controllers and worker-0 |
| OAM | Operations, administration and maintenance network of StarlingX |
| OCUDU | The open-source gNB software that the container images run |
| Open Fronthaul | The O-RAN fronthaul interface between the DU and the RU, split 7.2x. It has the C-plane, the U-plane, the S-plane and the M-plane |
| PCI | Physical cell identity of the cell (`pci` in the gNB values) |
| PCI address | The bus address of a PCI Express device, for example `0000:3b:02.0` |
| PF, VF | Physical function and virtual function of an SR-IOV NIC |
| PFCP | Packet Forwarding Control Protocol between the SMF and the UPF |
| PHC | PTP hardware clock, the clock on the fronthaul NIC |
| phone | The 5G phone with the test SIM. It is the user equipment (UE) of this guide |
| PLMN | Public land mobile network identity. The guides use the test PLMN 00101 |
| PR1450-78E | The tested RU model of Pegatron |
| PRACH | Physical random access channel. The phone sends its first message on it |
| PRB | Physical resource block. 100 MHz at 30 kHz SCS has 273 PRB |
| PSA | Pod Security Admission of Kubernetes |
| PTP | Precision Time Protocol. `ptp4l` locks the PHC to the grandmaster, and `phc2sys` sets the system clock from the PHC |
| PXE | Network boot. The worker installs StarlingX by PXE from the controllers |
| RAN | Radio access network: the gNB, the CU, the DU and the RU |
| RFC | A standard document of the IETF. RFC 5737 and RFC 7042 define the documentation address ranges |
| RU | Radio unit, the O-RAN split 7.2x radio. The tested RU is a Pegatron PR1450-78E |
| S-plane | Synchronization plane of the fronthaul. PTP carries it from the grandmaster to the fronthaul NIC and the RU |
| SCS | Subcarrier spacing. The guides use 30 kHz |
| SCTP | Stream Control Transmission Protocol. N2 uses it on port 38412 |
| SHA-256 | The checksum that `sha256sum` prints |
| SIM | The card in the phone that holds IMSI, K and OPc |
| SMF | Session Management Function of the 5G core. It gives the phone its address |
| SR-IOV | Single Root I/O Virtualization. It splits one NIC port into VFs |
| SST | Slice/service type. The guides use slice SST 1 |
| TAC | Tracking area code. The guides use TAC 1 |
| TAI | Tracking area identity: the PLMN and the TAC of a cell (`amf.tai` in the core configuration) |
| TDD | Time division duplex. The tested pattern is 10 slots: 7 downlink, 2 uplink and 1 mixed |
| TX, RX | Transmit and receive |
| UE | User equipment. In this guide, the phone |
| UPF | User Plane Function of the 5G core. It ends N3 and holds the UE address pool |
| Uu | The radio interface between the UE and the RU, in band n78 |
| VFIO | The Linux driver framework that gives a VF to a DPDK program in user space (`vfio-pci`) |
| VLAN | The IEEE 802.1Q tag of the fronthaul frames |
| VM | Virtual machine |
| worker | The bare-metal StarlingX host that runs the gNB pods. Its host name is worker-0 |
| XML | The file format of the M-plane configuration |
| YANG | The data modelling language of NETCONF. O-RAN defines the YANG modules of the RU |
