#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Add one SIM to the Open5GS database, with slice SST 1 and DNN internet.
# Run on the core host. The script asks for K and OPc and does not show them.
# Usage: add-subscriber.sh <IMSI>
# The SIM vendor gives IMSI, K and OPc. Do not write them into a file of this repository.

set -euo pipefail

DBCTL="${DBCTL:-/opt/open5gs/build/misc/db/open5gs-dbctl}"   # built with Open5GS, not installed

imsi="${1:-}"
if ! [[ "$imsi" =~ ^[0-9]{15}$ ]]; then
    echo "Usage: $0 <IMSI>   (15 digits)" >&2
    exit 1
fi

read -r -s -p "K (32 hex digits): " k; echo
read -r -s -p "OPc (32 hex digits): " opc; echo
for value in "$k" "$opc"; do
    if ! [[ "$value" =~ ^[0-9A-Fa-f]{32}$ ]]; then
        echo "K and OPc must each have 32 hex digits." >&2
        exit 1
    fi
done

"$DBCTL" add "$imsi" "$k" "$opc" > /dev/null
count=$(mongosh --quiet open5gs --eval "db.subscribers.countDocuments({imsi: \"$imsi\"})")
echo "Subscribers with IMSI $imsi: $count (expected: 1)."
[ "$count" = "1" ]
