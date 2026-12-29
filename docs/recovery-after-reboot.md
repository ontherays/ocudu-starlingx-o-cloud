# Recovery after a reboot

Use this page after a reboot of one host. Each section lists what comes back without help, what you must check, and the command that restores a missing item.

| Host | Comes back without help | Check |
|---|---|---|
| KVM host | The bridges, the KVM host ports in stxbr2 and the controller VMs, through `stx-vms-up.service` | Section 1 |
| Worker | The StarlingX configuration, PTP, the VF trust through `fh-vf-trust.service`, and the gNB or DU pod | Section 2 |
| PTP grandmaster or fronthaul switch | Nothing on the worker | [05](05-ptp-timing.md), section 5 |
| RU | Its saved settings only | Section 3 |
| Core host (Open5GS) | The enabled units: MongoDB, `open5gs-tun`, `open5gs@*`, `n6-forwarding` | Section 4 |

## 1. KVM host

```bash
# On the KVM host, as root.
# Expected: four lines, stxbr1 to stxbr4, each one UP.
ip link show | grep stxbr
# Expected: controllerstorage-controller-0 and controllerstorage-controller-1 are "running".
virsh list --all
# Expected: "master stxbr2 state forwarding".
bridge link | grep <KVM_MGMT_PORT>
```

If the worker port is not in stxbr2, check `KVM_MGMT_PORT` in `/usr/local/sbin/stx-vms-up.sh`. Then add the port again.

```bash
# On the KVM host, as root.
# Add the port to stxbr2 and set it up. Expected: no output.
ip link set <KVM_MGMT_PORT> master stxbr2 up
```

Then wait until `system host-list` on controller-0 shows each host as available.

## 2. Worker

StarlingX deletes and creates again each pod with the label `restart-on-reboot: "true"` after the system starts. The [StarlingX 11.0 release notes](https://docs.starlingx.io/r/stx.11.0/releasenotes/index.html) require this label on pods with SR-IOV interfaces. The charts ocudu-gnb and ocudu-du set it.

1. Check the worker and the PTP lock.

   ```bash
   # On controller-0, as sysadmin, after: source /etc/platform/openrc
   # Expected: worker-0 is unlocked, enabled and available.
   system host-list
   ```

   On worker-0, do the steps of [05](05-ptp-timing.md), section 3.

2. Check the VF trust, the VFIO rule and the host folders.

   ```bash
   # On worker-0, as sysadmin.
   # Expected: active
   systemctl is-active fh-vf-trust.service
   # Expected: the fronthaul VF line shows "spoof checking off" and "trust on".
   ip -d link show <FH_NIC> | grep -E "^ +vf "
   # Expected: the rule line SUBSYSTEM=="vfio", MODE="0666".
   cat /etc/udev/rules.d/99-vfio.rules
   # Expected: the two folders.
   ls -ld /mnt/gnb-runtime /mnt/debugging-logs
   ```

   If an item is missing, do its step in [09](09-cluster-and-host-preparation.md) again.

3. Check the pods.

   ```bash
   # On controller-0, as sysadmin.
   # Expected: the gNB pod, or the CU and DU pods, 1/1 Running.
   kubectl get pods -n <NAMESPACE> -o wide
   ```

   Then do the log checks of [10](10-deploy-monolithic.md) or [12](12-deploy-cu-du-and-cleanup.md).

## 3. RU

The `edit-config` of [06](06-radio-unit.md) writes to the `running` datastore. After an RU reboot, do step 6 of [06](06-radio-unit.md). If the carriers or the DU MAC are missing, do step 5 again.

## 4. Core host

```bash
# On the core host, as root.
# Expected: "0 loaded units listed".
systemctl --no-pager --state=failed list-units 'open5gs@*'
# Expected: ogstun with 10.45.0.1/16.
ip -br addr show ogstun
# Expected: 1
cat /proc/sys/net/ipv4/ip_forward
```

If a check fails, see [the optional Open5GS guide](optional-open5gs-from-scratch.md).
