# Open5GS

Files for an Open5GS v2.8.0 5G core on its own server. [The optional Open5GS guide](../docs/optional-open5gs-from-scratch.md) installs them. A site that has a 5G core already needs none of these files ([07](../docs/07-core-network.md)).

| File | Install as | Purpose | You change |
|---|---|---|---|
| [all_open5gs.yaml](all_open5gs.yaml) | `/etc/open5gs/all_open5gs.yaml` | One configuration for all 5G network functions: PLMN 00101, TAC 1, SST 1, UE pool 10.45.0.0/16 | `192.168.204.110` to your `<AMF_IP>` |
| [open5gs@.service](open5gs@.service) | `/etc/systemd/system/open5gs@.service` | One unit instance for each network function, with one log file each | Nothing |
| [open5gs-tun.service](open5gs-tun.service) | `/etc/systemd/system/open5gs-tun.service` | Creates `ogstun` with 10.45.0.1/16 before the UPF starts | Nothing |
| [n6-forwarding.sh](n6-forwarding.sh) | `/usr/local/sbin/n6-forwarding.sh` | IP forwarding and NAT from the UE pool to the N6 NIC | `N6_NIC` |
| [n6-forwarding.service](n6-forwarding.service) | `/etc/systemd/system/n6-forwarding.service` | Runs `n6-forwarding.sh` at boot | Nothing |
| [add-subscriber.sh](add-subscriber.sh) | Run it from this folder | Adds one SIM with `open5gs-dbctl`. It asks for K and OPc and does not store them | The IMSI argument |

`all_open5gs.yaml` comes from the Open5GS sample configuration and keeps its licence, AGPL-3.0-or-later. [NOTICE](../NOTICE) lists the changes. Keep SIM keys out of this repository. The [.gitignore](../.gitignore) file ignores `sim-values*` and `subscribers*.csv`.
