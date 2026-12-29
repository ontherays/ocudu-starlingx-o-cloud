# Radio unit

M-plane files for the RU. [06](../docs/06-radio-unit.md) fills them, checks them and sends them to the RU with `netopeer2-cli`.

| File | Purpose | You change |
|---|---|---|
| [interface-processing-element.xml.tmpl](interface-processing-element.xml.tmpl) | The RU interfaces and the processing element: RU MAC, DU MAC and VLAN (`ietf-interfaces`, `o-ran-interfaces`, `o-ran-processing-element`) | Nothing. The script fills it |
| [uplane-conf-100m-4x4.xml.tmpl](uplane-conf-100m-4x4.xml.tmpl) | The U-plane configuration (`o-ran-uplane-conf`): 100 MHz, 30 kHz SCS, 273 PRB, 4 TX and 4 RX endpoints, 4 PRACH endpoints, 2 TX and 2 RX carriers | Nothing. The script fills it |
| [carrier-off.xml.tmpl](carrier-off.xml.tmpl) | Sets each TX and RX carrier to `INACTIVE` (`o-ran-uplane-conf`), so that the RU stops transmission. The tested system did not use it | Nothing. The script fills it |
| [render-and-check.sh](render-and-check.sh) | Fills the templates into `radio-unit/out/`, checks that no placeholder is left and that the XML is well formed, and compares MAC, VLAN and frequency with your values file | `RU_MAC`, `DU_MAC`, `VLAN_ID` and `TX_GAIN_DB`. `TX_GAIN_DB` has no default. For another RU model, also the RU names |

`uplane-conf-100m-4x4.xml` sets each carrier to `ACTIVE`, so the RU can start radio transmission. Read the warning in [06](../docs/06-radio-unit.md) before you send it. 24.0 dB was the TX gain on the tested RU, in a shield box.

The RU names in `render-and-check.sh` are the names of the tested RU, a Pegatron PR1450-78E. The [.gitignore](../.gitignore) file ignores `radio-unit/out/`, because the filled files hold site MAC addresses.
