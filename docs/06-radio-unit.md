# 06. Radio unit

## 1. Goal

Configure the RU over its M-plane, so that it uses the same carrier, MAC addresses and VLAN as the gNB or the DU. At the end, the RU is locked to PTP and both carriers are ready.

## 2. Before you start

- The worker is locked to the PTP grandmaster ([05](05-ptp-timing.md)).
- The RU connects to the fronthaul switch, and it is in the same PTP domain (24).
- You have the M-plane address `<RU_MPLANE_IP>`, the user `<RU_USER>` and its password from the RU vendor.
- A Linux host in the M-plane network has `netopeer2-cli` from the [Netopeer2 project](https://github.com/CESNET/netopeer2), bash and python3 with PyYAML.
- A copy of this repository is on the M-plane host. To get it, run `git clone https://github.com/ontherays/ocudu-starlingx-o-cloud.git` there. Without internet access, copy the folder from another host with `scp -r`.
- You have the site values `<RU_MAC>`, `<DU_MAC>` and `<VLAN_ID>` ([find-your-values](find-your-values.md)).

The RU console commands in this guide are the commands of the tested RU, a Pegatron PR1450-78E. Another RU has other commands. The M-plane steps use the O-RAN YANG modules `ietf-interfaces`, `o-ran-interfaces`, `o-ran-processing-element`, `o-ran-uplane-conf` and `o-ran-sync`.

The two templates in [radio-unit](../radio-unit/README.md) hold the tested U-plane configuration: 100 MHz, 30 kHz SCS, 273 PRB, 4 TX and 4 RX ports. The eAxC IDs are 0 to 3 for the downlink and the uplink, and 4 to 7 for PRACH.

| RU value | gNB or DU value | Tested value |
|---|---|---|
| `ru-mac-address` and the interface `mac-address` | `ru_mac_addr` | `<RU_MAC>` |
| `o-du-mac-address` | `du_mac_addr` | `<DU_MAC>` |
| `vlan-id` | `vlan_tag_cp` and `vlan_tag_up` | `<VLAN_ID>` |
| `center-of-channel-bandwidth` | `dl_arfcn` | 3750000000 Hz and ARFCN 650000 |
| `gain` of the TX carriers | none | `<TX_GAIN_DB>`. 24.0 dB was tested on the PR1450-78E in a shield box |
| `iq-bitwidth` 9, `BLOCK_FLOATING_POINT` | `compr_method_*: bfp`, `compr_bitwidth_*: 9` | 9-bit BFP |

## 3. Steps

1. Open the RU console with SSH, and check PTP. Right after a boot the RU shows `HOLDOVER`. It reaches `LOCKED` within a few minutes.

   ```text
   # On the M-plane host. Expected: the PR1450 banner, a password prompt, then the PR1450# prompt.
   ssh <RU_USER>@<RU_MPLANE_IP>
   # On the RU console.
   # Expected: sync-state LOCKED, lock-state LOCKED, grandmaster-clock-class 6.
   show ptp-status
   ```

2. Open [render-and-check.sh](../radio-unit/render-and-check.sh). Set `RU_MAC`, `DU_MAC`, `VLAN_ID` and `TX_GAIN_DB` at its top. `TX_GAIN_DB` has no default, and the script stops until you set it.
3. If your RU is not the tested model, change the RU names in the script. These are the interface, processing element, endpoint and carrier names. Use the names that the RU manual or `get-config` gives.
4. Fill the templates. Step 12 of [09](09-cluster-and-host-preparation.md) compares them with your values file later.

   ```bash
   # On the M-plane host, in the folder of this repository.
   # Fill and check the files. Expected: one "ok" line per file, then the folder of the filled files.
   radio-unit/render-and-check.sh
   ```

> **Warning:** Step 5 sets each TX and RX carrier to `ACTIVE`, so the RU can start radio transmission. Before step 5, use a shield box or cabled RF, or have a licence for the band. Connect each antenna port of the RU to an antenna or a load.

5. Send `interface-processing-element.xml` and `uplane-conf-100m-4x4.xml` to the RU. Type the commands at the `>` prompt of `netopeer2-cli`. The first connection asks you to accept the host key of the RU.

   ```text
   # On the M-plane host, in radio-unit/out.
   netopeer2-cli
   > connect --host <RU_MPLANE_IP> --port 830 --login <RU_USER>
   # Expected after each edit-config: OK
   > edit-config --target running --config=interface-processing-element.xml
   > edit-config --target running --config=uplane-conf-100m-4x4.xml
   ```

6. Read back what the RU uses. `OK` only tells you that the RU accepted the XML.

   ```text
   # In the same netopeer2-cli session.
   # Expected: <sync-state>LOCKED</sync-state>
   > get --filter-xpath /o-ran-sync:sync/sync-status
   # Expected: your VLAN in <vlan-id> and your DU MAC in <o-du-mac-address>.
   > get-config --source running --filter-xpath /o-ran-processing-element:processing-elements
   # Expected: <active>ACTIVE</active> and <state>READY</state> for each TX carrier and each RX carrier.
   > get --filter-xpath /o-ran-uplane-conf:user-plane-configuration/tx-array-carriers
   > get --filter-xpath /o-ran-uplane-conf:user-plane-configuration/rx-array-carriers
   > quit
   ```

7. Stop the radio transmission when the tests are complete. `helm uninstall` stops the gNB or the DU, but the RU carriers stay `ACTIVE`. Send `carrier-off.xml` to set them to `INACTIVE`. The tested system did not use this file.

   ```text
   # On the M-plane host, in radio-unit/out, in netopeer2-cli after the connect command of step 5.
   # Expected: OK
   > edit-config --target running --config=carrier-off.xml
   # Expected: <active>INACTIVE</active> for each TX carrier and each RX carrier.
   > get --filter-xpath /o-ran-uplane-conf:user-plane-configuration/tx-array-carriers
   > get --filter-xpath /o-ran-uplane-conf:user-plane-configuration/rx-array-carriers
   ```

## 4. Check

- `sync-state` is `LOCKED`.
- `vlan-id` and `o-du-mac-address` are the values of your gNB or DU values file.
- Each carrier is `ACTIVE` and `READY`.

After the gNB or the DU starts, `show radio console 0` on the RU console shows the live fronthaul counters and the power of each radio chain.

## 5. If it fails

| What you see | Meaning | Action |
|---|---|---|
| `render-and-check.sh` prints `FAIL` | A template value differs from your values file, or a placeholder is left | Correct the value at the top of the script or in your values file |
| `edit-config` prints `ERROR` | The RU refused the XML, often because a name is not an RU name | Read the names with `get-config --source running` and set them in the script |
| `state BUSY` | The RU still applies the change | Read the carriers again in a few seconds |
| `state DISABLED` with `active ACTIVE` | The RU cannot start the carrier | Check PTP (step 1) and the RU system log (`show syslog`) |
| `sync-state` is not `LOCKED` | The RU receives no PTP | Correct PTP first: the grandmaster, the switch, and `show ptp-log` on the RU |
| The carriers or the DU MAC are missing after an RU reboot | The edit went to the `running` datastore only | Do steps 5 and 6 again |

## 6. Next

Check the 5G core: [07. Core network](07-core-network.md).
