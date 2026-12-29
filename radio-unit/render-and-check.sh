#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Fill the radio-unit templates and check the files before you send them to the RU.
# Run on any host with bash and python3: radio-unit/render-and-check.sh [gNB or DU values file]
# Expected output: one "ok" line per check, then the folder with the filled files.

set -euo pipefail

RU_MAC="<RU_MAC>"            # MAC of the RU fronthaul port
DU_MAC="<DU_MAC>"            # MAC that the RU sends uplink to; du_mac_addr of the gNB or DU
VLAN_ID="<VLAN_ID>"          # fronthaul VLAN of the C-plane and the U-plane
CENTER_FREQ_HZ=3750000000    # carrier centre; equals dl_arfcn 650000
TX_GAIN_DB="<TX_GAIN_DB>"     # TX gain of each carrier in dB. No default. 24.0 was tested on the PR1450-78E in a shield box
# Names that the RU defines. These are the names on the tested RU.
RU_PORT_INTERFACE="fm1-mac9"
RU_CUPLANE_INTERFACE="cuplane"
PE_NAME="pse3"
TX_ENDPOINTS=(tx-ep0 tx-ep1 tx-ep2 tx-ep3)
RX_ENDPOINTS=(rx-ep0 rx-ep1 rx-ep2 rx-ep3)
PRACH_ENDPOINTS=(prach-ep0 prach-ep1 prach-ep2 prach-ep3)
TX_CARRIERS=(tx-carr0 tx-carr1)
RX_CARRIERS=(rx-carr0 rx-carr1)

DIR="$(cd "$(dirname "$0")" && pwd)"
OUT_DIR="${OUT_DIR:-$DIR/out}"
VALUES_FILE="${1:-}"

if [[ "$RU_MAC$DU_MAC$VLAN_ID$TX_GAIN_DB" == *"<"* ]]; then
    echo "Set RU_MAC, DU_MAC, VLAN_ID and TX_GAIN_DB at the top of $0." >&2
    exit 1
fi
if ! [[ "$TX_GAIN_DB" =~ ^-?[0-9]+(\.[0-9]+)?$ ]]; then
    echo "TX_GAIN_DB must be a number of dB, for example 10.0." >&2
    exit 1
fi

# One sed expression per placeholder.
subst=(-e "s|<RU_MAC>|$RU_MAC|g" -e "s|<DU_MAC>|$DU_MAC|g" -e "s|<VLAN_ID>|$VLAN_ID|g"
       -e "s|<CENTER_FREQ_HZ>|$CENTER_FREQ_HZ|g" -e "s|<TX_GAIN_DB>|$TX_GAIN_DB|g"
       -e "s|<RU_PORT_INTERFACE>|$RU_PORT_INTERFACE|g" -e "s|<RU_CUPLANE_INTERFACE>|$RU_CUPLANE_INTERFACE|g"
       -e "s|<PE_NAME>|$PE_NAME|g")
add_list() {
    local prefix="$1"; shift
    local i=0 name
    for name in "$@"; do
        subst+=(-e "s|<${prefix}_${i}>|$name|g")
        i=$((i + 1))
    done
}
add_list TX_ENDPOINT "${TX_ENDPOINTS[@]}"
add_list RX_ENDPOINT "${RX_ENDPOINTS[@]}"
add_list PRACH_ENDPOINT "${PRACH_ENDPOINTS[@]}"
add_list TX_CARRIER "${TX_CARRIERS[@]}"
add_list RX_CARRIER "${RX_CARRIERS[@]}"

mkdir -p "$OUT_DIR"
for tmpl in "$DIR"/*.xml.tmpl; do
    out="$OUT_DIR/$(basename "$tmpl" .tmpl)"
    sed "${subst[@]}" -e '/^<!--.*-->$/d' "$tmpl" > "$out"
    if grep -qE '<[A-Z][A-Z0-9_]*>' "$out"; then
        echo "FAIL $(basename "$out"): placeholders left: $(grep -oE '<[A-Z][A-Z0-9_]*>' "$out" | sort -u | tr '\n' ' ')" >&2
        exit 1
    fi
    python3 -I -c 'import sys, xml.dom.minidom as m; m.parseString("<r>" + open(sys.argv[1]).read() + "</r>")' "$out"
    echo "ok $(basename "$out"): no placeholder left, well-formed XML"
done

if [ -n "$VALUES_FILE" ]; then
    python3 -I - "$VALUES_FILE" "$RU_MAC" "$DU_MAC" "$VLAN_ID" "$CENTER_FREQ_HZ" <<'PY'
import sys, yaml
path, ru_mac, du_mac, vlan, freq = sys.argv[1:]
values = yaml.safe_load(open(path))
cfg = yaml.safe_load(next(iter(values["config"].values())))
cell = cfg["ru_ofh"]["cells"][0]
arfcn = cfg["cell_cfg"]["dl_arfcn"]
errors = []
if str(cell["ru_mac_addr"]).lower() != ru_mac.lower(): errors.append("ru_mac_addr differs from RU_MAC")
if str(cell["du_mac_addr"]).lower() != du_mac.lower(): errors.append("du_mac_addr differs from DU_MAC")
if not str(cell["vlan_tag_cp"]) == str(cell["vlan_tag_up"]) == vlan: errors.append("vlan_tag_cp or vlan_tag_up differs from VLAN_ID")
# TS 38.104 global raster, 3000 MHz to 24250 MHz: F = 3000 MHz + 15 kHz x (N - 600000)
if 3000000000 + 15000 * (int(arfcn) - 600000) != int(freq): errors.append(f"dl_arfcn {arfcn} differs from CENTER_FREQ_HZ")
for e in errors: print("FAIL " + e, file=sys.stderr)
if errors: sys.exit(1)
print(f"ok {path}: MACs, VLAN and dl_arfcn {arfcn} match")
PY
fi
echo "Filled files: $OUT_DIR"
