# Kubernetes manifests

Objects that the charts need and do not create. [09](../docs/09-cluster-and-host-preparation.md) applies them one time. Copy each file to a `-private.yaml` copy and replace the placeholders in the copy.

| File | Object | You change |
|---|---|---|
| [namespace.yaml](namespace.yaml) | The namespace, with Pod Security Admission level `privileged` | `<NAMESPACE>` |
| [nad-core-net.yaml](nad-core-net.yaml) | NAD `ocudu-core-net`: macvlan on the management port of the worker, for N2 and N3 | `<NAMESPACE>`, `<CORE_NIC>`, and the route if the AMF is in another subnet |
| [nad-f1-net.yaml](nad-f1-net.yaml) | NAD `ocudu-f1-net`: the bridge `ocudu-f1-br` on the worker, for F1 | `<NAMESPACE>` |

The pod addresses come from the `ips` field of the Multus annotation in the values files, not from these files.
