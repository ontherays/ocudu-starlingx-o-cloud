# 08. Choose the image

## 1. Goal

Choose the public OCUDU image that matches the CPU of the worker, and set it in your values files.

## 2. Before you start

The charts use the public images of the OCUDU project, in the [OCUDU container registry](https://gitlab.com/ocudu/ocudu/container_registry). The images need no pull secret.

| Chart | Image | Runs |
|---|---|---|
| [ocudu-gnb](../charts/ocudu-gnb/README.md) | `registry.gitlab.com/ocudu/ocudu/images/gnb-dpdk` | The monolithic gNB, with DPDK for the fronthaul |
| [ocudu-du](../charts/ocudu-du/README.md) | `registry.gitlab.com/ocudu/ocudu/images/du-dpdk` | The DU, with DPDK for the fronthaul |
| [ocudu-cu](../charts/ocudu-cu/README.md) | `registry.gitlab.com/ocudu/ocudu/images/cu` | The CU |

Each image has a tag for each CPU instruction level. The charts use the tag `ubuntu-24.04-avx2-20261113_690d1c25-stable`. It is a build of OCUDU commit 690d1c25fc, a public commit after release 26.10.

| Tag | CPU flag that it needs |
|---|---|
| `ubuntu-24.04-avx2-20261113_690d1c25-stable` | avx2 |
| `ubuntu-24.04-avx512-20261113_690d1c25-stable` | avx512f |

Do not use a tag that ends in `-latest`. The upstream chart defaults use `ubuntu-24.04-<variant>-latest`, and this tag moves with each nightly build. Builds from 2026-12-09 on changed the PRACH checks. The values of this repository were not tested with those builds.

## 3. Steps

1. Read the CPU flags of the worker.

   ```bash
   # On worker-0, as sysadmin.
   # Print the AVX flags. Expected on the tested Xeon Gold 6326: avx2 and avx512f.
   lscpu | grep -o -w -E 'avx512f|avx2' | sort -u
   ```

2. If the output has `avx512f`, you can use the avx512 tag. Step 10 of [09](09-cluster-and-host-preparation.md) sets it in `image.tag` of each values file.

   ```yaml
   image:
     tag: ubuntu-24.04-avx512-20261113_690d1c25-stable
   ```

3. If the output has only `avx2`, keep the default tag.
4. If worker-0 cannot pull from `registry.gitlab.com`, see the registry options in [09](09-cluster-and-host-preparation.md).

## 4. Check

The tag in each values file exists in the [OCUDU container registry](https://gitlab.com/ocudu/ocudu/container_registry), and the worker has the CPU flag of that tag.

## 5. Next

Prepare the cluster and the worker: [09. Cluster and host preparation](09-cluster-and-host-preparation.md).
