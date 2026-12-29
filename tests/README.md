# Tests

| File | Checks | Run |
|---|---|---|
| [check-charts.sh](check-charts.sh) | `helm lint` and `helm template` of the three charts with the files of [example-values](../example-values/README.md). It fails if a placeholder of a chart is left in the render | `tests/check-charts.sh` |

The script needs helm. Expected output: one `ok` line for each chart, then `All charts passed.`. Run it after each change to a chart or to an example file.
