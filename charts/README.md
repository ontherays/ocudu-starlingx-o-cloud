# Charts

Three Helm charts deploy OCUDU on the worker. They come from the OCUDU Helm charts project and keep its licence, BSD-3-Clause-Open-MPI ([COPYRIGHT](COPYRIGHT)). [NOTICE](../NOTICE) lists the changes of this repository.

| Chart | Deploys | Image | Guide |
|---|---|---|---|
| [ocudu-gnb](ocudu-gnb/README.md) | The monolithic gNB | `gnb-dpdk` | [10](../docs/10-deploy-monolithic.md) |
| [ocudu-cu](ocudu-cu/README.md) | The CU | `cu` | [12](../docs/12-deploy-cu-du-and-cleanup.md) |
| [ocudu-du](ocudu-du/README.md) | The DU | `du-dpdk` | [12](../docs/12-deploy-cu-du-and-cleanup.md) |

Do not edit the `values.yaml` file of a chart. Copy the example file from [example-values](../example-values/README.md), and set your site values in the copy ([09](../docs/09-cluster-and-host-preparation.md)). The `values.yaml` files hold placeholders such as `<WORKER>`. [find-your-values](../docs/find-your-values.md) defines each placeholder.

The upstream history of each chart is in its changelog: [ocudu-gnb](ocudu-gnb/CHANGELOG.md), [ocudu-cu](ocudu-cu/CHANGELOG.md), [ocudu-du](ocudu-du/CHANGELOG.md).
