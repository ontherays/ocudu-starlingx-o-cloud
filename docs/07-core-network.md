# 07. Core network

## 1. Goal

Make sure that a running 5G core gives everything that the gNB or the CU and the phone need. This guide does not install a core. To install Open5GS on a new server, use [the optional Open5GS guide](optional-open5gs-from-scratch.md).

## 2. Before you start

The gNB pod and the CU pod reach the core over the management network of the worker, as on the tested system. The NAD `ocudu-core-net` ([09](09-cluster-and-host-preparation.md)) gives each pod a macvlan interface on `<CORE_NIC>`, the management port of the worker, with a static address. The core host has an address on the same network.

This path fits a lab. It does not separate the user traffic from the StarlingX management traffic.

- The pod addresses and the core host address must be outside every StarlingX address pool. [03](03-starlingx-controllers.md) narrows the management pool, and [find-your-values](find-your-values.md#free-core-addresses) shows the check.
- A separate worker port for N2 and N3 is an option, but the tested system did not use it. The StarlingX 11.0 page [Interface Provisioning](https://docs.starlingx.io/r/stx.11.0/node_management/kubernetes/node_interfaces/interface-provisioning.html) describes the interface setup. Use that port as `<CORE_NIC>`.

## 3. Steps

1. Compare your core with this table. Change the core or your values file where a value differs.

   | Item | Value in this repository | Key in the values files | Key in the example Open5GS file |
   |---|---|---|---|
   | AMF N2 address | `<AMF_IP>`, SCTP port 38412 | `cu_cp.amf.addr` (gNB), `cu_cp.amf.addrs` (CU) | `amf.ngap.server` |
   | PLMN | 00101 | `cell_cfg.plmn` (gNB, DU), `plmn_list` in `cu_cp.amf.supported_tracking_areas` (gNB, CU) | `amf.guami`, `amf.tai`, `amf.plmn_support` |
   | TAC | 1 | `cell_cfg.tac` (gNB, DU), `tac` in `supported_tracking_areas` (gNB, CU) | `amf.tai` |
   | Slice | SST 1, no SD | `tai_slice_support_list` (gNB, CU) | `amf.plmn_support.s_nssai` |
   | UPF N3 address | GTP-U on UDP port 2152, reachable from the pod address | none. The SMF gives it to the gNB through the AMF | `upf.gtpu.server` |
   | DNN | `internet` | none | The subscriber record. `open5gs-dbctl add` sets `internet` |
   | UE address pool | 10.45.0.0/16, gateway 10.45.0.1 | none | `smf.session` and `upf.session` |
   | N6 | The UPF forwards UE traffic to the internet or to a data network | none | [n6-forwarding.sh](../open5gs/n6-forwarding.sh) |
   | Subscriber | IMSI, K and OPc of your SIM, with DNN `internet` and SST 1 | none | [add-subscriber.sh](../open5gs/add-subscriber.sh) |

2. If the AMF is in another subnet than the pod, add a route to the NAD. The route line is a comment in [nad-core-net.yaml](../kubernetes/nad-core-net.yaml).
3. Install iperf3 on a host that reaches the UE address pool, for example the core host. [11](11-attach-and-data-test.md) uses it.

## 4. Check

These checks work on a Linux core host. For another core, use the documentation of that core.

```bash
# On the core host.
# Expected: a line with LPORT 38412. This is the AMF SCTP endpoint for N2.
cat /proc/net/sctp/eps
# Expected: a UDP socket on port 2152 (GTP-U for N3).
ss -lnup | grep -E ':2152|:8805'
```

## 5. If it fails

| Symptom | Cause | Action |
|---|---|---|
| No LPORT 38412 line | The AMF does not run, or the sctp kernel module is not loaded | Check the AMF log. For Open5GS, see [the optional guide](optional-open5gs-from-scratch.md) |
| The gNB log never shows `N2: Connection to AMF ... completed` | No route between the pod address and `<AMF_IP>` | See [troubleshooting](troubleshooting.md) |

## 6. Next

Choose the container images: [08. Choose the image](08-choose-image.md).
