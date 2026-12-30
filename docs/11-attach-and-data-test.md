# 11. Attach and data test

## 1. Goal

Connect the phone to the cell, and show that it has an IP address, answers ping and passes iperf3 traffic. Run this test after [10](10-deploy-monolithic.md), and again after [12](12-deploy-cu-du-and-cleanup.md).

## 2. Before you start

- The gNB, or the CU and DU pair, runs and has an N2 connection to the AMF.
- The 5G core has a subscriber for the SIM of the phone ([07](07-core-network.md)). For Open5GS, [add-subscriber.sh](../open5gs/add-subscriber.sh) adds it.
- The phone is in flight mode.
- A host with `adb` connects to the phone over USB, and USB debugging is on in the phone.
- The phone has an iperf3 server: a standalone iperf3 binary for its CPU at `/data/local/tmp/iperf3`, or an iperf3 app from the app store. The tested phone used the binary, iperf3 3.18.
- The core host has iperf3, and it routes the UE address pool 10.45.0.0/16. With Open5GS, the `ogstun` interface gives this route. Another host with a route to the pool can replace the core host in steps 4, 6 and 7.

The phone needs these network values. The menu names differ for each phone model.

| Phone setting | Value |
|---|---|
| Network mode | 5G (standalone) |
| Network | PLMN 00101 |
| APN | `internet` |

## 3. Steps

1. Take the phone out of flight mode, by hand or with adb.

   ```bash
   # On the adb host.
   # Expected: the phone is listed with the state "device".
   adb devices
   # Turn flight mode off. Expected: no output.
   adb shell cmd connectivity airplane-mode disable
   ```

2. Check the registration in the core.

   ```bash
   # On the core host, for Open5GS.
   # Expected: one "Registration complete" line for the IMSI of the phone.
   grep -a 'Registration complete' /var/log/open5gs/amfd.log | tail -1
   ```

   The Open5GS log lines of a good attach are in [expected-logs.md](../example-values/expected-logs.md#5g-core-open5gs).

3. Read the address of the phone.

   ```bash
   # On the adb host.
   # Expected: an inet address in 10.45.0.0/16. This address is <UE_IP>.
   adb shell ip -f inet addr show
   ```

4. Ping the phone from the core host.

   ```bash
   # On the core host.
   # Expected: "4 packets transmitted, 4 received, 0% packet loss".
   ping -c 4 <UE_IP>
   ```

5. Start the iperf3 server on the phone. Keep this command open. With an iperf3 app, start the server in the app on port 5201.

   ```bash
   # On the adb host.
   # Expected: "Server listening on 5201".
   adb shell /data/local/tmp/iperf3 -s
   ```

6. Send downlink traffic, from the core host to the phone.

   ```bash
   # On the core host.
   # Expected: one line per second for 20 seconds, the sender and receiver summary lines, then "iperf Done.".
   iperf3 -c <UE_IP> -t 20
   ```

7. Send uplink traffic, from the phone to the core host. The `-R` option reverses the direction.

   ```bash
   # On the core host.
   # Expected: one line per second for 20 seconds, the sender and receiver summary lines, then "iperf Done.".
   iperf3 -c <UE_IP> -t 20 -R
   ```

8. Stop the iperf3 server on the phone with Ctrl+C.

## 4. Check

The test passes when all of these are true:

- The core shows `Registration complete`.
- The phone has an address in 10.45.0.0/16.
- `ping` shows 0% packet loss.
- `iperf3` ends with `iperf Done.` for the downlink and for the uplink.

The results of the tested system are in [test results](test-results.md), for information only.

## 5. If it fails

| Symptom | First check | Details |
|---|---|---|
| The phone does not see the cell | VF trust and spoof check on the worker | [troubleshooting](troubleshooting.md#phone-does-not-attach) |
| Registration, but no address | The DNN and the slice of the subscriber | [troubleshooting](troubleshooting.md#registration-without-a-session) |
| An address, but no ping | N6 forwarding on the core host and the route to 10.45.0.0/16 | [troubleshooting](troubleshooting.md#no-ping-to-the-phone) |

## 6. Next

Deploy the CU and the DU: [12. Deploy the CU and DU, and clean up](12-deploy-cu-du-and-cleanup.md).
