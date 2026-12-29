# 03. StarlingX controllers

## 1. Goal

Install StarlingX 11.0 on controller-0 and controller-1, as a duplex system with controller storage. At the end, both controllers are unlocked, enabled and available.

## 2. Before you start

- The bridges exist and controller-0 boots from the ISO ([02](02-kvm-host-and-bridges.md)).
- You have chosen the two passwords `<ADMIN_PASSWORD>` and `<SYSADMIN_PASSWORD>`. Do not write them into a file of this repository.

The steps come from the StarlingX 11.0 page [Install StarlingX Kubernetes on Virtual Standard with Controller Storage](https://docs.starlingx.io/r/stx.11.0/deploy_install_guides/release/virtual/controller_storage_install_kubernetes.html). The interface names enp7s1 (OAM) and enp7s2 (management) are the names in the virtual machines of the `virtual-deployment` scripts.

`localhost.yml.example` narrows the management address pool to 192.168.204.1 to 192.168.204.99. The addresses 192.168.204.100 to 192.168.204.254 stay free for the core host and the pods ([07](07-core-network.md)). The management pool is an install-time-only value of the page [Ansible Bootstrap Configurations](https://docs.starlingx.io/r/stx.11.0/deploy_install_guides/release/ansible_bootstrap_configs.html). It cannot change after the install. Before the first unlock of controller-0, you can run the bootstrap again with new values.

## 3. Steps

1. Open the console of controller-0 and start the install.

   ```bash
   # On the KVM host, as root.
   # Open the serial console. Press ESC if the first installer menu is not on the screen.
   virsh console controllerstorage-controller-0
   ```

   In the first menu, select "Standard Controller Configuration". In the second menu, select "Serial Console". The install takes 5 to 10 minutes, then controller-0 reboots.

2. Log in as `sysadmin` with the password `sysadmin`. Set a new password when the system asks for it. This new password is `<SYSADMIN_PASSWORD>`.
3. Give controller-0 an OAM address, so that the bootstrap can reach the internet.

   ```bash
   # On controller-0, as sysadmin. These are the default OAM addresses of the virtual deployment.
   export CONTROLLER0_OAM_CIDR=10.10.10.3/24
   export DEFAULT_OAM_GATEWAY=10.10.10.1
   # Add the address, set the link up and add the default route. Expected: no output.
   sudo ip address add $CONTROLLER0_OAM_CIDR dev enp7s1
   sudo ip link set up dev enp7s1
   sudo ip route add default via $DEFAULT_OAM_GATEWAY dev enp7s1
   ```

4. Copy [localhost.yml.example](../host-setup/controller/localhost.yml.example) to `/home/sysadmin/localhost.yml` on controller-0.

   ```bash
   # On the KVM host, in the folder of this repository.
   # Copy the bootstrap overrides to controller-0. Expected: scp asks for the sysadmin password, then copies one file.
   scp host-setup/controller/localhost.yml.example sysadmin@10.10.10.3:localhost.yml
   ```

5. On controller-0, open `localhost.yml` in an editor. Replace `<ADMIN_PASSWORD>` and `<SYSADMIN_PASSWORD>`.
6. Run the bootstrap playbook.

   ```bash
   # On controller-0, as sysadmin, in /home/sysadmin.
   # Bootstrap the first controller. Expected: the play recap shows failed=0. It takes 15 to 30 minutes.
   ansible-playbook /usr/share/ansible/stx-ansible/playbooks/bootstrap.yml
   ```

7. Set the OAM and management interfaces of controller-0.

   ```bash
   # On controller-0, as sysadmin.
   # Load the admin credentials for the system and kubectl commands.
   source /etc/platform/openrc
   OAM_IF=enp7s1
   MGMT_IF=enp7s2
   # Remove the networks of the loopback interface.
   system host-if-modify controller-0 lo -c none
   IFNET_UUIDS=$(system interface-network-list controller-0 | awk '{if ($6=="lo") print $4;}')
   for UUID in $IFNET_UUIDS; do
       system interface-network-remove ${UUID}
   done
   # Give OAM to enp7s1, and management and cluster host to enp7s2.
   system host-if-modify controller-0 $OAM_IF -c platform
   system interface-network-assign controller-0 $OAM_IF oam
   system host-if-modify controller-0 $MGMT_IF -c platform
   system interface-network-assign controller-0 $MGMT_IF mgmt
   system interface-network-assign controller-0 $MGMT_IF cluster-host
   ```

8. Set the NTP servers.

   ```bash
   # On controller-0, as sysadmin.
   # Expected: no error message.
   system ntp-modify ntpservers=0.pool.ntp.org,1.pool.ntp.org
   ```

9. Unlock controller-0. It reboots and comes into service in 5 to 10 minutes.

   ```bash
   # On controller-0, as sysadmin.
   system host-unlock controller-0
   ```

10. Start controller-1. It boots over the management network.

    ```bash
    # On the KVM host, as root.
    virsh start controllerstorage-controller-1
    ```

11. Give controller-1 its personality.

    ```bash
    # On controller-0, as sysadmin, after: source /etc/platform/openrc
    # Expected: a host with id 2 and hostname None, locked, disabled and offline.
    system host-list
    # Make host 2 a controller. This starts the install of controller-1.
    system host-update 2 personality=controller
    ```

12. Wait until `system host-list` shows controller-1 as locked, disabled and online. The install takes 5 to 10 minutes.
13. Set the interfaces of controller-1 and unlock it.

    ```bash
    # On controller-0, as sysadmin.
    # Give OAM to enp7s1 and cluster host to mgmt0. The install sets up mgmt0.
    OAM_IF=enp7s1
    system host-if-modify controller-1 $OAM_IF -c platform
    system interface-network-assign controller-1 $OAM_IF oam
    system interface-network-assign controller-1 mgmt0 cluster-host
    # Unlock controller-1. It reboots and comes into service in 5 to 10 minutes.
    system host-unlock controller-1
    ```

After controller-1 is in service, the `system` commands work only on the active controller. Log in at the OAM floating address 10.10.10.2, which always reaches the active controller.

```bash
# On the KVM host, or on another host in the OAM network.
# Log in to the active controller. Expected: a password prompt, then the shell prompt of the active controller.
ssh sysadmin@10.10.10.2
```

The next guides copy this repository and your private values files to controller-0. If controller-1 becomes the active controller, copy these files to controller-1 as well.

This guide needs no storage backend, because the charts use hostPath volumes. The 11.0 page names host-based Ceph as optional. The [StarlingX 11.0 release notes](https://docs.starlingx.io/r/stx.11.0/releasenotes/index.html) deprecate host-based Ceph and make Rook Ceph mandatory for new deployments.

## 4. Check

```bash
# On controller-0, as sysadmin, after: source /etc/platform/openrc
# Expected: controller-0 and controller-1 are unlocked, enabled and available.
system host-list
# Expected: controller-0 and controller-1 are Ready.
kubectl get nodes
# Expected: a number greater than 0. Each service group has a standby on the other controller.
system servicegroup-list | grep -c standby
# Expected: no alarm that you cannot explain.
fm alarm-list
```

## 5. If it fails

| Symptom | Cause | Action |
|---|---|---|
| The console shows no menu | The first menu went past | Press ESC to go back to the first menu |
| The bootstrap cannot download images | No OAM route to the internet | Check step 3 and the NAT rule that `setup_network.sh` adds on the KVM host |
| `system host-unlock controller-0` refuses | An interface has no network | Check `system interface-network-list controller-0`. A controller needs an OAM interface |
| controller-1 does not appear in the host list | It did not boot from the network | Check `virsh list --all` on the KVM host and the stxbr2 bridge |

## 6. Next

Install the worker: [04. Worker node](04-worker-node.md).
