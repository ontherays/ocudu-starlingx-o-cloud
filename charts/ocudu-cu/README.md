# ocudu-cu

This chart deploys the OCUDU CU, with the CU-CP and the CU-UP in one pod. Chart version 1.5.0. [12](../../docs/12-deploy-cu-du-and-cleanup.md) installs it before the DU.

| Item | Value |
|---|---|
| Image | `registry.gitlab.com/ocudu/ocudu/images/cu`, tag from [08](../../docs/08-choose-image.md) |
| Worker resources | 4 CPUs and 4Gi of memory |
| Pod networks | `ocudu-core-net` with `<CU_CORE_IP>` (N2 and N3), and `ocudu-f1-net` with `<CU_F1_IP>` (F1) |
| Host folder | `/mnt/debugging-logs` |

The entrypoint script of this chart does not write the pod address into the configuration. The CU uses the addresses of your values file.

Set these placeholders: `<WORKER>`, `<CU_CORE_IP>`, `<CORE_PREFIX_LEN>`, `<CU_F1_IP>`, `<F1_PREFIX_LEN>`, `<GNB_ID>` and `<AMF_IP>`. [example-values/cu-values.yaml](../../example-values/cu-values.yaml) shows each one with an example value.
