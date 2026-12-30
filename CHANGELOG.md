# Changelog

## 0.1.0 (unreleased)

First public version.

- Guides 01 to 06 for the platform: hardware and BIOS, KVM host, StarlingX 11.0 controllers, worker, PTP and radio unit.
- Guides 07 to 12 for the gNB: core requirements, image choice, cluster preparation, monolithic gNB, attach and data test, CU and DU.
- Optional guide: Open5GS v2.8.0 from source.
- Reference pages: find your values, troubleshooting, recovery after a reboot, glossary.
- Helm charts ocudu-gnb, ocudu-cu and ocudu-du, from the OCUDU Helm charts project, with the changes in [NOTICE](NOTICE).
- Host scripts and units for the KVM host, the controller and the worker.
- Kubernetes manifests for the namespace and the two pod networks.
- Open5GS configuration, units and subscriber script.
- Radio unit M-plane templates and their check script.
- Example values and expected logs.
- Chart check script `tests/check-charts.sh`.
- Live test on 2026-12-29: the monolithic gNB and the CU and DU pair ran one time each with the public images on StarlingX 10.0.
- Test results page: the ping and iperf3 results of 2026-12-29.
