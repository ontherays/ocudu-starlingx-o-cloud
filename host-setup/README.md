# Host setup

Scripts, units and examples that run on the hosts, outside Kubernetes. Each file has its variables or placeholders at the top.

| File | Host | Purpose | Guide | You change |
|---|---|---|---|---|
| [kvm-host/stx-vms-up.sh](kvm-host/stx-vms-up.sh) | KVM host | Creates the StarlingX bridges, adds the KVM host ports to stxbr2 and starts the controller VMs after a reboot | [02](../docs/02-kvm-host-and-bridges.md) | `STX_LIBVIRT_DIR`, `KVM_MGMT_PORT` |
| [kvm-host/stx-vms-up.service](kvm-host/stx-vms-up.service) | KVM host | Runs `stx-vms-up.sh` at boot | [02](../docs/02-kvm-host-and-bridges.md) | Nothing. On a host with `virtqemud.socket` in place of `libvirtd.service`, the unit name ([02](../docs/02-kvm-host-and-bridges.md)) |
| [controller/localhost.yml.example](controller/localhost.yml.example) | controller-0 | Bootstrap overrides for a duplex system with the default OAM addresses | [03](../docs/03-starlingx-controllers.md) | `<ADMIN_PASSWORD>`, `<SYSADMIN_PASSWORD>` |
| [controller/configure-worker.sh](controller/configure-worker.sh) | controller-0 | Configures the locked worker: SR-IOV, labels, kernel, CPUs, hugepages and PTP | [04](../docs/04-worker-node.md) | `FH_NIC`, `PTP_DOMAIN` for another grandmaster domain, and the counts for another CPU ([01](../docs/01-hardware-and-bios.md)) |
| [worker/99-vfio.rules](worker/99-vfio.rules) | worker-0 | Lets the pods open the VFIO devices | [09](../docs/09-cluster-and-host-preparation.md) | Nothing |
| [worker/fh-vf-trust.sh](worker/fh-vf-trust.sh) | worker-0 | Sets trust on and spoof check off for the fronthaul VF | [09](../docs/09-cluster-and-host-preparation.md) | `FH_NIC`, `VF_PCI_ADDRESS` |
| [worker/fh-vf-trust.service](worker/fh-vf-trust.service) | worker-0 | Runs `fh-vf-trust.sh` at boot, before kubelet | [09](../docs/09-cluster-and-host-preparation.md) | Nothing |
