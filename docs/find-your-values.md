# Find your values

The files of this repository use placeholders such as `<WORKER>`. Each placeholder has one meaning everywhere. The example values in [example-values](../example-values/README.md) come from documentation address and MAC ranges (RFC 5737 and RFC 7042). The core addresses are in the free part of the StarlingX default management subnet 192.168.204.0/24 ([03](03-starlingx-controllers.md)). Do not use the example values on a real network.

Keep site values out of this repository. The [.gitignore](../.gitignore) file blocks `*-private.yaml`, `*.env` and SIM value files.

## Placeholders

| Placeholder | Meaning | Example value | How to find it |
|---|---|---|---|
| `<WORKER>` | Kubernetes node name of the worker | `worker-0` | `kubectl get nodes` on controller-0 |
| `<NAMESPACE>` | Kubernetes namespace of the OCUDU pods | `ocudu` | Choose it. `kubectl get ns` on controller-0 lists the names in use |
| `<FH_NIC>` | Interface name of the fronthaul NIC port on the worker | `ens2f1` | `system host-port-list <WORKER>` on controller-0 |
| `<FH_PCI_ADDRESS>` | PCI address of `<FH_NIC>` | `0000:3b:00.1` | `system host-port-list <WORKER>` on controller-0 |
| `<VF_PCI_ADDRESS>` | PCI address of the fronthaul VF that the device plugin gives to the pod | `0000:3b:02.0` | See [the VF address](#the-vf-address) below |
| `<RU_MAC>` | MAC address of the RU fronthaul port | `00:00:5e:00:53:01` | The RU label or manual, or `get-config --source running` on the RU M-plane ([06](06-radio-unit.md)) |
| `<DU_MAC>` | MAC address that the RU sends uplink frames to | `00:00:5e:00:53:02` | Choose a unicast MAC that no other device on the fronthaul VLAN uses. The RU and the gNB or DU must use the same value |
| `<VLAN_ID>` | Fronthaul VLAN of the C-plane and the U-plane | `10` | The VLAN that the fronthaul switch port and the RU use |
| `<AMF_IP>` | N2 address of the AMF | `192.168.204.110` | `cat /proc/net/sctp/eps` on the core host. The AMF line has LPORT 38412 |
| `<GNB_CORE_IP>` | Core network address of the monolithic gNB pod | `192.168.204.120` | See [free core addresses](#free-core-addresses) below |
| `<CU_CORE_IP>` | Core network address of the CU pod | `192.168.204.121` | See [free core addresses](#free-core-addresses) below |
| `<CORE_PREFIX_LEN>` | Prefix length of the management subnet | `24` | `management_subnet` in `localhost.yml` ([03](03-starlingx-controllers.md)) |
| `<CORE_NIC>` | Worker NIC for N2 and N3: the management port of the worker ([07](07-core-network.md)) | `eno2` | The port of the interface `mgmt0` in `system host-if-list <WORKER>` on controller-0 |
| `<AMF_SUBNET>`, `<CORE_GATEWAY_IP>` | Only when the AMF is in another subnet: that subnet and the gateway to it | `203.0.113.0/24`, `192.168.204.100` | `ip route` on the core host |
| `<CU_F1_IP>`, `<DU_F1_IP>` | F1 addresses of the CU and the DU | `198.51.100.1`, `198.51.100.2` | Any private subnet that `ip route` on the worker does not show |
| `<F1_PREFIX_LEN>` | Prefix length of the F1 subnet | `24` | Your choice of F1 subnet |
| `<GNB_ID>` | gNB identifier. The CU and the DU must use the same value | `1` | Choose it |
| `<TIMING_CPU>` | CPU of the fronthaul timing thread. It must be an isolated CPU | `3` | See [isolated CPUs](#isolated-cpus) below |
| `<KVM_MGMT_PORT>` | KVM host NIC in stxbr2 that connects to the management port of the worker. `stx-vms-up.sh` adds it to stxbr2 at each boot | `eno3` | `ip -br link` on the KVM host |
| `<ID>` | StarlingX host id of a new host | `3` | `system host-list` on controller-0 ([04](04-worker-node.md)) |
| `<STX_LIBVIRT_DIR>` | Folder of `setup_network.sh` on the KVM host | `/root/virtual-deployment/libvirt` | The folder where you cloned `virtual-deployment` ([02](02-kvm-host-and-bridges.md)) |
| `<ADMIN_PASSWORD>`, `<SYSADMIN_PASSWORD>` | StarlingX passwords | none | Choose them. Never write them into a file of this repository |
| `<CORE_HOST_NIC>` | Core host NIC on the management network of the worker | `eth0` | `ip -br addr` on the core host |
| `<N6_NIC>` | Core host NIC with the route to the internet | `eth1` | `ip route show default` on the core host |
| `<IMSI>` | IMSI of the test SIM | none | The SIM data sheet. K and OPc come with it |
| `<UE_IP>` | Address of the phone in the UE pool 10.45.0.0/16 | `10.45.0.2` | The SMF log line `UE SUPI[...] DNN[internet] IPv4[...]` ([11](11-attach-and-data-test.md)) |
| `<YOUR_VALUES_FILE>` | Your gNB or DU values file | `gnb-values-private.yaml` | [09](09-cluster-and-host-preparation.md), step 10 |
| `<CELL_ID>` | Cell identity that the AMF logs. It contains `<GNB_ID>` | none | The AMF log |
| `<PULL_SECRET>`, `<REGISTRY>`, `<REGISTRY_USER>`, `<REGISTRY_PASSWORD>`, `<REGISTRY_EMAIL>` | Only for a private copy of the images: the pull secret name and the registry login | none | Your registry |
| `<RU_MPLANE_IP>`, `<RU_USER>` | M-plane address and user of the RU | none | The RU manual or the RU vendor |
| `<TX_GAIN_DB>` | TX gain of each RU carrier, in dB | none | The gain that your spectrum licence and RF setup allow. 24.0 dB was tested on the PR1450-78E in a shield box ([06](06-radio-unit.md)) |

## The VF address

[configure-worker.sh](../host-setup/controller/configure-worker.sh) makes 4 VFs on the fronthaul NIC and binds one of them to `vfio-pci`. The device plugin gives this VF to the gNB or DU pod. Read its PCI address on worker-0 after the first unlock. The `-k` option of [lspci](https://man7.org/linux/man-pages/man8/lspci.8.html) shows the driver of each device.

```bash
# On worker-0, as sysadmin.
# List the VFs with their drivers. Expected: 4 VFs of the fronthaul NIC, one of them with "Kernel driver in use: vfio-pci".
lspci -D -k | grep -A 2 'Virtual Function'
```

The address of the VF with `vfio-pci` is `<VF_PCI_ADDRESS>`. Write it in two keys of your values file: `network_interface` and the `-a` option of `hal.eal_args`. The entrypoint script replaces only `network_interface`. After the first deploy, the pod log shows the same address: `SR-IOV devices detected: <VF_PCI_ADDRESS>`. The StarlingX 11.0 page [Set up pods to use SR-IOV](https://docs.starlingx.io/r/stx.11.0/node_management/kubernetes/hardware_acceleration_devices/set-up-pods-to-use-sriov.html) shows a second way to read it, from the environment of the pod.

```bash
# On controller-0, as sysadmin, while the gNB pod runs. For the DU pod, use $DU from 12.
# Expected: PCIDEVICE_INTEL_COM_PCI_SRIOV_NET_FRONTHAUL=<VF_PCI_ADDRESS>
kubectl exec -n <NAMESPACE> $POD -- env | grep PCIDEVICE_INTEL_COM_PCI_SRIOV_NET_FRONTHAUL
```

## Free core addresses

The gNB pod and the CU pod need an address in the management subnet that no host and no StarlingX pool uses. With `localhost.yml.example`, the free addresses are 192.168.204.100 to 192.168.204.254.

```bash
# On the core host.
# Check that the address is free. Expected: 100% packet loss.
ping -c 2 <GNB_CORE_IP>
```

```bash
# On controller-0, as sysadmin, after: source /etc/platform/openrc
# List the StarlingX address pools. Expected: no pool contains <GNB_CORE_IP>.
system addrpool-list
```

## Isolated CPUs

```bash
# On controller-0, as sysadmin, after: source /etc/platform/openrc
# Print the CPU numbers with the application-isolated function. Expected: 15 numbers on the tested worker, 3 to 31, odd only.
system host-cpu-list <WORKER> | awk -F'|' '$8 ~ /Application-isolated/ {print $3}' | xargs
```

Use one of these numbers for `<TIMING_CPU>`. The list after `@` in `hal.eal_args` must contain the same CPUs. The entrypoint script of the charts replaces that list at start with the CPUs of the pod.
