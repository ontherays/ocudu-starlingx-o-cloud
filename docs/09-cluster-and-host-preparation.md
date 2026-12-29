# 09. Cluster and host preparation

## 1. Goal

Create the namespace and the pod networks, prepare the worker for DPDK, and write your values files. At the end, the cluster and the worker are ready for the first deploy.

## 2. Before you start

- worker-0 is available and locked to PTP ([04](04-worker-node.md), [05](05-ptp-timing.md)).
- The RU has its M-plane configuration ([06](06-radio-unit.md)).
- You have the site values of [find-your-values](find-your-values.md).
- worker-0 can pull images from `registry.gitlab.com`. If it cannot, push the images to the StarlingX local registry `registry.local:9001`. The StarlingX 11.0 pages [Local Docker Registry](https://docs.starlingx.io/r/stx.11.0/admintasks/kubernetes/local-docker-registry.html) and [Use an Image from the Local Docker Registry in a Container Spec](https://docs.starlingx.io/r/stx.11.0/usertasks/kubernetes/using-an-image-from-the-local-docker-registry-in-a-container-spec.html) describe it.

This guide runs `kubectl` and `helm` on controller-0 as sysadmin, after `source /etc/platform/openrc`. The StarlingX 11.0 page [Helm Package Manager](https://docs.starlingx.io/r/stx.11.0/admintasks/kubernetes/kubernetes-admin-tutorials-helm-package-manager.html) states that controllers have a Helm v3 client for admins. To use a remote workstation, see [Install Kubectl and Helm Clients Directly on a Host](https://docs.starlingx.io/r/stx.11.0/usertasks/kubernetes/kubernetes-user-tutorials-installing-kubectl-and-helm-clients-directly-on-a-host.html).

Keep site files out of git. The [.gitignore](../.gitignore) file ignores each file that ends in `-private.yaml`.

## 3. Steps

1. Clone this repository on controller-0. Without internet access, copy the folder from another host with `scp -r`.

   ```bash
   # On controller-0, as sysadmin. Expected: "Cloning into 'ocudu-starlingx-o-cloud'...".
   git clone https://github.com/ontherays/ocudu-starlingx-o-cloud.git
   ```

2. Copy the files of [kubernetes](../kubernetes/README.md) to private copies, and replace each placeholder in the copies.

   ```bash
   # On controller-0, as sysadmin, in the folder of this repository.
   cp kubernetes/namespace.yaml namespace-private.yaml
   cp kubernetes/nad-core-net.yaml nad-core-net-private.yaml
   cp kubernetes/nad-f1-net.yaml nad-f1-net-private.yaml
   ```

   [example-values/nad-core-net.yaml](../example-values/nad-core-net.yaml) shows a filled core network file, with a route example.

3. Create the namespace and the two pod networks.

   ```bash
   # On controller-0, as sysadmin, after: source /etc/platform/openrc
   # Expected: "namespace/<NAMESPACE> created".
   kubectl apply -f namespace-private.yaml
   # Expected: one "networkattachmentdefinition.k8s.cni.cncf.io/... created" line for each file.
   kubectl apply -f nad-core-net-private.yaml
   kubectl apply -f nad-f1-net-private.yaml
   ```

   | Object | Type | Used by |
   |---|---|---|
   | `<NAMESPACE>` | Namespace with Pod Security Admission level `privileged` | All OCUDU pods. The gNB pod is privileged |
   | `ocudu-core-net` | macvlan on `<CORE_NIC>`, the management port of the worker, static addresses | The gNB pod and the CU pod, for N2 and N3 |
   | `ocudu-f1-net` | Linux bridge `ocudu-f1-br` on the worker, static addresses | The CU pod and the DU pod, for F1. Both pods must run on the same worker |

4. Optional: do this step if the images are in another registry. Set `image.repository` in each values file to the image path there. If the registry needs a login, create a pull secret. The command is on the Kubernetes page [Pull an Image from a Private Registry](https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/). Then set `imagePullSecrets` to `[{name: <PULL_SECRET>}]` in each values file.

   ```bash
   # On controller-0, as sysadmin.
   # Expected: "secret/<PULL_SECRET> created".
   kubectl create secret docker-registry <PULL_SECRET> --docker-server=<REGISTRY> --docker-username=<REGISTRY_USER> --docker-password=<REGISTRY_PASSWORD> --docker-email=<REGISTRY_EMAIL> -n <NAMESPACE>
   ```

5. On worker-0, let the pods open the VFIO devices. The rule is the same line as [99-vfio.rules](../host-setup/worker/99-vfio.rules). Without it, the gNB log shows `EAL: Cannot open /dev/vfio/<n>: Permission denied`. The ocudu-gnb changelog names the containerd setting `device_ownership_from_security_context` as a requirement. On the tested system, this udev rule replaces it.

   ```bash
   # On worker-0, as sysadmin.
   # Write the rule. Expected: the rule line.
   echo 'SUBSYSTEM=="vfio", MODE="0666"' | sudo tee /etc/udev/rules.d/99-vfio.rules
   # Load the rule and apply it to the present devices. Expected: no output.
   sudo udevadm control --reload-rules
   sudo udevadm trigger --subsystem-match=vfio
   ```

6. On worker-0, create the host folders of the charts. Without them, the pod log shows `mktemp: ... Permission denied`.

   ```bash
   # On worker-0, as sysadmin.
   # Create the folders and let the pod user write to them. Expected: no output.
   sudo mkdir -p /mnt/gnb-runtime /mnt/debugging-logs
   sudo chmod 777 /mnt/gnb-runtime /mnt/debugging-logs
   ```

7. Find `<VF_PCI_ADDRESS>`, the VF that uses `vfio-pci` ([find-your-values](find-your-values.md#the-vf-address)).
8. Install the VF trust unit on worker-0. The RU sends uplink frames to `<DU_MAC>`, and the VF receives them only with trust on and spoof check off. A reboot or an unlock clears both settings.
9. Copy [fh-vf-trust.sh](../host-setup/worker/fh-vf-trust.sh) and [fh-vf-trust.service](../host-setup/worker/fh-vf-trust.service) to worker-0. Set `FH_NIC` and `VF_PCI_ADDRESS` at the top of the script.

   ```bash
   # On worker-0, as sysadmin, in the folder with the two files.
   # Install the script and the unit. Expected: no output.
   sudo mkdir -p /etc/ocudu
   sudo cp fh-vf-trust.sh /etc/ocudu/fh-vf-trust.sh
   sudo cp fh-vf-trust.service /etc/systemd/system/fh-vf-trust.service
   sudo systemctl daemon-reload
   # Start the unit now and at each boot. Expected: a "Created symlink" line.
   sudo systemctl enable --now fh-vf-trust.service
   ```

10. Write your values files. Copy each example file of [example-values](../example-values/README.md) that you need, and replace the example values with your site values. Set `image.tag` to the tag of [08](08-choose-image.md).

    ```bash
    # On controller-0, as sysadmin, in the folder of this repository.
    cp example-values/gnb-values.yaml gnb-values-private.yaml
    cp example-values/cu-values.yaml cu-values-private.yaml
    cp example-values/du-values.yaml du-values-private.yaml
    ```

11. Check each chart with your values file.

    ```bash
    # On controller-0, as sysadmin, in the folder of this repository.
    # Expected: "1 chart(s) linted, 0 chart(s) failed".
    helm lint charts/ocudu-gnb -f gnb-values-private.yaml
    helm lint charts/ocudu-cu -f cu-values-private.yaml
    helm lint charts/ocudu-du -f du-values-private.yaml
    # Find example values and placeholders that are left in your files. Expected: no output.
    grep -nE '192\.168\.204\.1(00|10|20|21)\b|198\.51\.100\.|203\.0\.113\.|00:00:5[eE]:00:53:|0000:3b:02\.0|\beno2\b|<[A-Z0-9_]+>' *-private.yaml
    ```

    If a line shows a value that is also your site value, for example the VF address, keep it.

12. Copy your gNB or DU values file to the M-plane host. Compare it with the filled RU files of [06](06-radio-unit.md).

    ```bash
    # On the M-plane host, in the folder of this repository.
    # Expected: one "ok" line per file, one "ok" line for your values file, then the folder of the filled files.
    radio-unit/render-and-check.sh <YOUR_VALUES_FILE>
    ```

    If the script reports a difference, correct the RU value or the values file. Then repeat steps 4 and 5 of [06](06-radio-unit.md).

## 4. Check

```bash
# On controller-0, as sysadmin.
# Expected: ocudu-core-net and ocudu-f1-net.
kubectl get net-attach-def -n <NAMESPACE>
```

```bash
# On worker-0, as sysadmin.
# Expected: the fronthaul VF line shows "spoof checking off" and "trust on".
ip -d link show <FH_NIC> | grep -E "^ +vf "
# Expected: active
systemctl is-active fh-vf-trust.service
# Expected: UP in the second column. The core network NAD needs this port up.
ip -br link show <CORE_NIC>
```

## 5. If it fails

| Symptom | Cause | Action |
|---|---|---|
| `fh-vf-trust.service` fails with "VF ... not found" | `VF_PCI_ADDRESS` is not a VF of `FH_NIC` | Find the address again ([find-your-values](find-your-values.md#the-vf-address)) |
| `kubectl apply` refuses the NAD | The namespace does not exist | Apply `namespace-private.yaml` first |
| `helm lint` fails | A YAML error in your values file | Compare your file with its example file |

## 6. Next

Deploy the monolithic gNB: [10. Deploy the monolithic gNB](10-deploy-monolithic.md).
