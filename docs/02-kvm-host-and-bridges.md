# 02. KVM host and bridges

## 1. Goal

Prepare the KVM host, create the StarlingX bridges, and define the controller virtual machines. At the end, controller-0 boots from the StarlingX 11.0 ISO.

## 2. Before you start

- The KVM host meets the requirements of the StarlingX 11.0 page [Prepare Host and Environment](https://docs.starlingx.io/r/stx.11.0/deploy_install_guides/release/virtual/controller_storage_environ.html). The page names Ubuntu 16.04 LTS 64-bit as the host operating system.
- The KVM host has the BIOS settings of [01](01-hardware-and-bios.md).
- The second NIC of the KVM host (`<KVM_MGMT_PORT>`) connects to the management port of the worker.
- A copy of this repository is on the KVM host.

The scripts of the StarlingX `virtual-deployment` repository make four bridges, stxbr1 to stxbr4. This guide uses two of them.

| Bridge | StarlingX network | Default subnet | Members |
|---|---|---|---|
| stxbr1 | OAM | 10.10.10.0/24. The KVM host has 10.10.10.1 | The OAM interface of each controller |
| stxbr2 | Management and cluster host | 192.168.204.0/24 and 192.168.206.0/24, the StarlingX bootstrap defaults | The management interface of each controller, and `<KVM_MGMT_PORT>` to the worker |

Do not run `setup_configuration.sh` again after you install the controllers. It defines the virtual machines again from their XML files and erases the install.

## 3. Steps

1. Update the package lists and clone the StarlingX tools.

   ```bash
   # On the KVM host, as root.
   # Update the package lists. Expected: the command ends with "Reading package lists... Done".
   apt-get update
   # Install git and clone the scripts. Expected: "Cloning into 'virtual-deployment'...".
   apt-get install -y git
   cd $HOME
   git clone https://opendev.org/starlingx/virtual-deployment.git
   ```

2. Install the packages that the scripts need, and turn off the firewall.

   ```bash
   # On the KVM host, as root.
   # Install KVM, libvirt and virt-manager.
   cd $HOME/virtual-deployment/libvirt
   bash install_packages.sh
   # Install the AppArmor profiles. On Ubuntu 16.04, reboot after this command.
   apt install -y apparmor-profiles
   # Install ufw, then turn it off. Expected from "ufw status": "Status: inactive".
   apt-get install -y ufw
   ufw disable
   ufw status
   ```

3. Download the StarlingX 11.0 ISO `starlingx-intel-x86-64-20251029043716-cd.iso` from the [11.0 ISO folder](https://mirror.starlingx.windriver.com/mirror/starlingx/release/11.0.0/debian/bullseye/amd64/monolithic/outputs/iso/).
4. Save the ISO as `$HOME/virtual-deployment/libvirt/bootimage.iso`.
5. Compare its SHA-256 sum with the sum in `StxChecksums`, in the same folder. The tool is [sha256sum](https://www.gnu.org/software/coreutils/manual/html_node/sha2-utilities.html).

   ```bash
   # On the KVM host, as root, in $HOME/virtual-deployment/libvirt.
   # Print the SHA-256 sum. Expected: ad9eb65ddcddf30fc6ec7f81efd4fcf531ed8535122b57ef639612edc9c6d922  bootimage.iso
   sha256sum bootimage.iso
   ```

6. Create the bridges.

   ```bash
   # On the KVM host, as root, in $HOME/virtual-deployment/libvirt.
   # Create stxbr1 to stxbr4, the KVM host address on stxbr1 and a NAT rule for the OAM network.
   bash setup_network.sh
   # Expected: four lines, stxbr1 to stxbr4, each one UP.
   ip link show | grep stxbr
   ```

7. Define the virtual machines and start controller-0.

   ```bash
   # On the KVM host, as root, in $HOME/virtual-deployment/libvirt.
   # Define the controller and worker VMs, and start controller-0.
   bash setup_configuration.sh -c controllerstorage -i ./bootimage.iso
   # Expected: controllerstorage-controller-0 is "running".
   virsh list --all
   ```

   The script also defines two worker VMs, controllerstorage-worker-0 and controllerstorage-worker-1. Do not start them. The worker of this guide is the bare-metal server. If no X server is present, virt-manager does not start, and you can ignore its errors.

8. Add `<KVM_MGMT_PORT>` to stxbr2 with NetworkManager, so that the worker can boot by PXE. The profile has autoconnect on, so the port joins stxbr2 again after a reboot.

   ```bash
   # On the KVM host, as root.
   # Add a bridge port profile. Expected: "Connection 'stxbr2-<KVM_MGMT_PORT>' (...) successfully added."
   nmcli con add type ethernet ifname <KVM_MGMT_PORT> con-name stxbr2-<KVM_MGMT_PORT> master stxbr2 slave-type bridge
   # Activate it. Expected: "Connection successfully activated".
   nmcli con up stxbr2-<KVM_MGMT_PORT>
   # Expected: a line for <KVM_MGMT_PORT> with "master stxbr2 state forwarding".
   bridge link | grep "master stxbr2"
   ```

9. Install the unit that makes the bridges and starts the controllers after a reboot of the KVM host. The files are [stx-vms-up.sh](../host-setup/kvm-host/stx-vms-up.sh) and [stx-vms-up.service](../host-setup/kvm-host/stx-vms-up.service).

   ```bash
   # On the KVM host, as root, in the folder of this repository.
   # Copy the script and the unit.
   cp host-setup/kvm-host/stx-vms-up.sh /usr/local/sbin/stx-vms-up.sh
   chmod 0755 /usr/local/sbin/stx-vms-up.sh
   cp host-setup/kvm-host/stx-vms-up.service /etc/systemd/system/stx-vms-up.service
   ```

10. Open `/usr/local/sbin/stx-vms-up.sh` in an editor. Set `STX_LIBVIRT_DIR` to the folder of `setup_network.sh`, for example `/root/virtual-deployment/libvirt`.
11. Enable the unit.

    ```bash
    # On the KVM host, as root.
    # Load the unit and start it at each boot. Expected: no output from daemon-reload, and a "Created symlink" line from enable.
    systemctl daemon-reload
    systemctl enable stx-vms-up.service
    ```

## 4. Check

```bash
# On the KVM host, as root.
# Expected: "master stxbr2 state forwarding" after the worker port has a link.
bridge link | grep <KVM_MGMT_PORT>
# Expected: enabled
systemctl is-enabled stx-vms-up.service
```

## 5. If it fails

| Symptom | Cause | Action |
|---|---|---|
| `ip link show` has no stxbr line after a reboot | The bridges do not survive a reboot | Check `systemctl status stx-vms-up.service`. The unit runs `setup_network.sh` |
| `bridge link` does not show `<KVM_MGMT_PORT>` | The port joined before the bridge existed | Run `ip link set <KVM_MGMT_PORT> master stxbr2 up` as root |
| virt-manager errors | No X server | Ignore them. The VMs run without virt-manager |

## 6. Next

Install the controllers: [03. StarlingX controllers](03-starlingx-controllers.md).
