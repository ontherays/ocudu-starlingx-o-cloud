# 04. Worker node

## 1. Goal

Install StarlingX on the bare-metal worker by PXE, and configure it for the gNB. At the end, worker-0 is unlocked, enabled and available, with a low-latency kernel, isolated cores, 1G hugepages and fronthaul VFs.

## 2. Before you start

- controller-0 and controller-1 are available ([03](03-starlingx-controllers.md)).
- The worker has the BIOS settings of [01](01-hardware-and-bios.md), and its disks have no partitions.
- `<KVM_MGMT_PORT>` on the KVM host is a member of stxbr2 ([02](02-kvm-host-and-bridges.md)).
- You know the install disk of the worker. This guide uses `/dev/sda`. If the worker has an operating system, `lsblk -d -o NAME,SIZE,MODEL` lists its disks.

The SR-IOV commands follow the StarlingX 11.0 pages [Provision SR-IOV interfaces using the CLI](https://docs.starlingx.io/r/stx.11.0/node_management/kubernetes/node_interfaces/provisioning-sr-iov-interfaces-using-the-cli.html) and [Provision SR-IOV VF interfaces using the CLI](https://docs.starlingx.io/r/stx.11.0/node_management/kubernetes/node_interfaces/provisioning-sr-iov-vf-interfaces-using-the-cli.html). The kernel command follows [Modify the kernel in the CLI](https://docs.starlingx.io/r/stx.11.0/deploy_install_guides/release/modify-the-kernel-in-the-cli-39f25220ec1b.html).

## 3. Steps

1. Power on the worker. It asks the controllers for an address on the management network.
2. Find the new host. StarlingX adds it with no host name.

   ```bash
   # On controller-0, as sysadmin, after: source /etc/platform/openrc
   # Expected: a new host with hostname None, locked, disabled and offline. Note its id.
   system host-list
   # Expected: mgmt_mac is the MAC of the worker management port.
   system host-show <ID> | grep -E "mgmt_mac|created_at"
   ```

3. Give the host its name, its personality and its install disk.

   ```bash
   # On controller-0, as sysadmin.
   system host-update <ID> personality=worker hostname=worker-0 boot_device=/dev/sda rootfs_device=/dev/sda install_output=text console=tty0
   # Expected: boot_device /dev/sda, console tty0, install_output text, rootfs_device /dev/sda
   system host-show worker-0 | grep -E "boot_device|console|install_output|rootfs_device"
   ```

4. Restart the worker with a one-time network boot. Use the boot menu of the worker or its BMC. The install erases `/dev/sda`.
5. Wait until `system host-list` shows worker-0 as locked, disabled and online. On the tested worker this took about one hour.
6. Find the name of the fronthaul port. Section 4 of [01](01-hardware-and-bios.md) shows `system host-port-list <WORKER>`.
7. Copy [configure-worker.sh](../host-setup/controller/configure-worker.sh) to controller-0.

   ```bash
   # On the KVM host, in the folder of this repository.
   # Expected: scp asks for the sysadmin password, then copies one file.
   scp host-setup/controller/configure-worker.sh sysadmin@10.10.10.3:configure-worker.sh
   ```

   Set `FH_NIC` at the top of the copy. If your grandmaster uses another PTP domain than 24, set `PTP_DOMAIN`. If your CPU differs from the tested CPU, also set the core and hugepage counts ([01](01-hardware-and-bios.md), section 4).
8. Run the script. It prints each `system` command before it runs it. It stops at the first error, and it skips each object that exists.

   ```bash
   # On controller-0, as sysadmin.
   # Configure the locked worker. Expected last line: "Done. Check the configuration, then run: system host-unlock worker-0"
   bash configure-worker.sh
   ```

   The script does these things on worker-0:

   | Area | Commands | Result |
   |---|---|---|
   | Platform network | `interface-network-assign mgmt0 cluster-host` | The cluster host network on the management port |
   | Fronthaul SR-IOV | `datanetwork-add`, `host-if-modify -c pci-sriov`, `host-if-add ... vf`, `interface-datanetwork-assign` | 4 VFs on `<FH_NIC>`, MTU 9216. One VF uses `vfio-pci` and gives the resource `intel.com/pci_sriov_net_fronthaul` |
   | Labels | `host-label-assign` | `dpdk`, `kube-topology-mgr-policy=restricted`, `sriovdp` and `sriovdp-vhostnet` |
   | Kernel | `host-kernel-modify lowlatency` | The low-latency kernel after the unlock |
   | CPU | `host-cpu-modify` | The platform and application-isolated cores of [01](01-hardware-and-bios.md) |
   | Memory | `host-memory-modify -1G` | 15 and 45 hugepages of 1G |
   | PTP | `ptp-instance-add` and the related commands | ptp4l and phc2sys on the fronthaul port ([05](05-ptp-timing.md)) |

9. Unlock worker-0. It reboots, possibly two times.

   ```bash
   # On controller-0, as sysadmin.
   system host-unlock worker-0
   # Repeat every few minutes. Expected: offline, then intest, then unlocked, enabled and available. This takes 20 to 40 minutes.
   system host-list
   ```

   The state "enabled, degraded" for a few minutes is normal while the services start.

## 4. Check

```bash
# On controller-0, as sysadmin, after: source /etc/platform/openrc
# Expected: worker-0 is Ready.
kubectl get nodes
# Expected: no alarm for worker-0.
fm alarm-list | grep -i worker-0
# Expected: lowlatency and lowlatency (provisioned and running).
system host-kernel-show worker-0
# Expected: app_hp_total_1G 15 on processor 0 and 45 on processor 1.
system host-memory-list worker-0
# Expected: 12 "0 Application", 4 "0 Platform", 15 "1 Application-isolated" and 1 "1 Platform".
system host-cpu-list worker-0 | awk -F'|' 'NR>3 && $4!="" {print $4, $8}' | sort | uniq -c
# Expected: windriver.com/isolcpus 15, hugepages-1Gi 60Gi and intel.com/pci_sriov_net_fronthaul 1.
kubectl describe node worker-0 | grep -A10 Allocatable
```

```bash
# On worker-0, as sysadmin. Log in from controller-0 with: ssh sysadmin@worker-0
# Expected: a real-time kernel. The tested StarlingX 10.0 worker showed 6.6.0-1-rt-amd64. StarlingX 11.0 uses kernel 6.12.40.
uname -r
# Expected: HugePages_Total: 60
grep -i hugepages_total /proc/meminfo
# Expected: mtu 9216 and four "vf" lines.
ip link show <FH_NIC>
```

## 5. If it fails

| Symptom | Cause | Action |
|---|---|---|
| No new host in `system host-list` | The worker does not reach stxbr2 | Check the cable and `bridge link` on the KVM host ([02](02-kvm-host-and-bridges.md)) |
| The script stops at another `system` command | That command failed. The objects of the earlier steps exist | Correct the cause that the error names. Run `bash configure-worker.sh` again. Lines that start with `= skip` show the objects that exist |
| The script stops with "worker-0 must be locked" | The worker is unlocked | Run `system host-lock worker-0`. Do not lock a worker that runs a gNB |
| No ptp4l or phc2sys service after the unlock | `clock_synchronization` was `ntp` at the unlock | Run `system host-update worker-0 clock_synchronization=ptp`, then lock and unlock worker-0 |
| The lock stops with "disabling-failed", and a `kube-sriov-cni` pod does not end | `multus` is missing from `/var/opt/cni/bin` on the worker | On worker-0, run `sudo cp -p /opt/cni/bin/multus /var/opt/cni/bin/multus`, then lock again |

## 6. Next

Check the PTP lock: [05. PTP timing](05-ptp-timing.md).
