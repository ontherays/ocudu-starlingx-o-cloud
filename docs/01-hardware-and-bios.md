# 01. Hardware and BIOS

## 1. Goal

Prepare the servers, the radio, the cables and the BIOS settings that the next guides use.

## 2. Before you start

You need the items in this table. The tested model is the hardware of the system that this guide comes from. Another model can work, but you must adapt the values that this guide names.

| Item | Tested model | Function |
|---|---|---|
| KVM host | Any x86_64 server with 8 cores, 32 GB RAM, a 500 GB disk and hardware virtualization | Runs controller-0 and controller-1 as virtual machines |
| Worker | 2x Intel Xeon Gold 6326 (16 cores each, 32 cores in total, HT off) | Runs the gNB, CU and DU pods |
| Fronthaul NIC | Intel E810, in the worker | Carries the C-plane, the U-plane and PTP |
| RU | Pegatron PR1450-78E (band n78, 4T4R) | Sends and receives the radio signal |
| Fronthaul switch | A switch that carries the fronthaul VLAN with an MTU of 9216 | Connects the worker and the RU |
| PTP grandmaster | A clock that the worker and the RU reach on the fronthaul network | Gives one time base to the worker and the RU |
| Core host | A server that runs the 5G core and has an address on the management network ([07](07-core-network.md)) | Registers the phone and carries its data |
| Phone and SIM | A 5G standalone phone with band n78, and a SIM with PLMN 00101 | The test user equipment |

The KVM host needs two NICs. The first NIC gives internet access. The second NIC connects to the management port of the worker, because the worker installs over this link by PXE. The management port of the worker also carries N2 and N3 to the core host.

## 3. Steps

1. Set the BIOS of the KVM host and of the worker to the values in this table.

   | Setting | Value | Reason |
   |---|---|---|
   | Logical processor (HT) | Disabled | One CPU number for each physical core |
   | VT-x | Enabled | KVM virtual machines |
   | VT-d (IOMMU) | Enabled | SR-IOV VFs for DPDK |
   | NUMA | Enabled | CPU and memory per socket |
   | CPU power management | Maximum performance | No frequency drop during a slot |
   | C-states | Disabled | No wake-up delay on the isolated cores |
   | Turbo | Controlled turbo enabled, with no frequency offset | A stable core frequency |
   | MADT core enumeration | Round robin | Even CPU numbers on socket 0, odd CPU numbers on socket 1 |
   | SR-IOV | Enabled | VFs on the fronthaul NIC |
   | Boot order | Disk, USB, PXE | The worker installs by a one-time network boot |
   | Boot mode | UEFI, Secure Boot off | The StarlingX installer |

2. Remove all partitions from every disk of the worker. Old partition tables cause install failures.
3. Connect the second NIC of the KVM host to the management port of the worker.
4. Connect the fronthaul NIC of the worker and the RU to the fronthaul switch.
5. Give the core host a link to the management network. On the tested system, the KVM host also ran the core. A separate core host can use a third KVM host NIC in stxbr2 ([02](02-kvm-host-and-bridges.md)).
6. Connect the M-plane host of [06](06-radio-unit.md) to a network that reaches the M-plane address of the RU.
7. Record the CPU layout of the worker. Section 4 tells you how to adapt it to another CPU.

## 4. CPU layout

The tested worker has 32 cores and HT off. Round-robin enumeration puts the even CPU numbers on NUMA node 0 and the odd CPU numbers on NUMA node 1. The fronthaul NIC is on NUMA node 1.

[configure-worker.sh](../host-setup/controller/configure-worker.sh) gives each core one function. The gNB pod gets its isolated cores and its hugepages from the NUMA node of the fronthaul NIC.

| Function | NUMA node 0 | NUMA node 1 | Use |
|---|---|---|---|
| Platform | 4 cores | 1 core | StarlingX and Kubernetes services |
| Application-isolated | 0 cores | 15 cores (CPU 3 to 31, odd) | The real-time threads of the gNB or the DU |
| Application | 12 cores | 0 cores | Other pods, for example the CU |
| 1G hugepages | 15 | 45 | DPDK memory. A gNB or DU pod requests 10 |

The charts request 15 `windriver.com/isolcpus`. `hal.eal_args` maps 14 DPDK lcores to the isolated CPUs. The entrypoint of the charts writes the CPU list of the pod into `hal.eal_args` at start.

To adapt the layout to another CPU:

1. Find the NUMA node of the fronthaul NIC with the commands below.
2. Put all isolated cores on that NUMA node.
3. Put most of the 1G hugepages on that NUMA node.
4. If HT is on, allocate isolated cores in multiples of two.
5. Change the variables at the top of `configure-worker.sh` to the new counts.
6. Change the keys in your values file that depend on the isolated CPUs: `windriver.com/isolcpus`, `hugepages-1Gi`, `hal.eal_args`, `timing_cpu` and `nof_threads`. In `hal.eal_args`, the lcore range `(0-13)` and the CPU list after `@` change. The entrypoint replaces only the CPU list. The example values are for 15 isolated CPUs.

```bash
# On controller-0, as sysadmin, after worker-0 is in the host list (04). First run: source /etc/platform/openrc
# List the worker ports with their PCI addresses. Expected: one line for each port of the fronthaul NIC.
system host-port-list <WORKER>
```

```bash
# On worker-0, as sysadmin. <FH_PCI_ADDRESS> is the PCI address of <FH_NIC> from the list above.
# Print the NUMA node of the fronthaul NIC. Expected on the tested worker: 1
cat /sys/bus/pci/devices/<FH_PCI_ADDRESS>/numa_node
# Print the CPU numbers of each NUMA node. Expected on the tested worker: even numbers on node0, odd numbers on node1
lscpu | grep -E 'NUMA node[0-9] CPU'
```

The rules for each CPU function are on the StarlingX 11.0 page [Configure CPU core assignments using the CLI](https://docs.starlingx.io/r/stx.11.0/node_management/kubernetes/configuring_cpu_core_assignments/configuring-cpu-core-assignments-using-cli-96ee12bdfc83.html). The HT rule is on [Isolate CPU cores to enhance application performance](https://docs.starlingx.io/r/stx.11.0/admintasks/kubernetes/isolating-cpu-cores-to-enhance-application-performance.html).

## 5. Next

Prepare the KVM host: [02. KVM host and bridges](02-kvm-host-and-bridges.md).
