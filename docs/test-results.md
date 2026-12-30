# Test results

This page gives the ping and iperf3 results of the test runs of 2026-12-29. For the full procedure, see [11. Attach and data test](11-attach-and-data-test.md).

## 1. Test conditions

The conditions were the same for both runs.

| Item | Value |
|---|---|
| Date | 2026-12-29 |
| Deployments | The monolithic gNB (`gnb-dpdk`), and the CU and DU pair (`cu`, `du-dpdk`) |
| Number of runs | One run of each deployment |
| Images | Public images, tag `ubuntu-24.04-avx2-20261113_690d1c25-stable` |
| Cloud platform | StarlingX 10.0 |
| 5G core | Open5GS v2.8.0 |
| RU | Pegatron PR1450-78E |
| Radio | Band n78, 100 MHz, 30 kHz SCS, 4T4R |
| iperf3 | One TCP stream for 20 seconds |
| iperf3 client | The core host |
| iperf3 server | The phone |

## 2. Commands

`<UE_IP>` is the address of the phone. Guide 11 shows [how to read it and how to start the iperf3 server](11-attach-and-data-test.md#3-steps).

```bash
# On the core host.
# Ping the phone.
ping -c 4 <UE_IP>
# Downlink, from the core host to the phone.
iperf3 -c <UE_IP> -t 20
# Uplink, from the phone to the core host.
iperf3 -c <UE_IP> -t 20 -R
```

## 3. Results

| Test | Monolithic gNB | CU and DU |
|---|---|---|
| ping | 4 transmitted, 4 received, 0% packet loss | 4 transmitted, 4 received, 0% packet loss |
| Downlink | 1.01 Gbit/s, received at the phone | About 995 Mbit/s |
| Uplink | About 65 Mbit/s, received at the core host | About 65 Mbit/s, received at the core host |

In both runs, `iperf3` ended with `iperf Done.` in both directions.

## 4. Example output

These are the summary lines on the phone for the monolithic gNB. The first line is the downlink, and the second line is the uplink.

```text
[  5]   0.00-20.03  sec  2.36 GBytes  1.01 Gbits/sec                  receiver
[  5]   0.00-20.02  sec   162 MBytes  67.8 Mbits/sec    0            sender
```

The uplink sender rate (67.8 Mbit/s) is higher than the received rate (about 65 Mbit/s), because the two sides measure at different points.

## 5. Meaning and limits of the results

- Each deployment ran one time. The results show that the data path works in both directions.
- The results are not a performance limit, and they are not a pass value for another system.
- With one run each, the results do not show that one deployment is faster than the other.
