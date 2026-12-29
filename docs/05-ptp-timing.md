# 05. PTP timing

## 1. Goal

Make sure that the worker follows the PTP grandmaster of the fronthaul network. The gNB, the DU and the RU need the same time base, or the RU drops the fronthaul frames.

## 2. Before you start

- worker-0 is available, and [configure-worker.sh](../host-setup/controller/configure-worker.sh) set its PTP configuration ([04](04-worker-node.md)).
- The PTP grandmaster sends PTP on the fronthaul network in domain 24. For another domain, use your number in place of 24 in the `pmc` commands.
- ptp4l on worker-0 uses `<FH_NIC>` itself, so its PTP frames have no VLAN tag. The fronthaul switch must carry these untagged frames.

The PTP commands follow the StarlingX 11.0 page [Configure PTP service using the CLI](https://docs.starlingx.io/r/stx.11.0/system_configuration/kubernetes/configuring-ptp-service-using-the-cli.html). The script sets these values:

| Object | Type | Values | Purpose |
|---|---|---|---|
| `ptp-fh` | ptp4l instance | `slaveOnly=1`, `domainNumber=24`, `summary_interval=0`, `logging_level=6`, `tx_timestamp_timeout=50` | Locks the PHC of the fronthaul NIC to the grandmaster |
| `ptp-fh-iface` | PTP interface on `<FH_NIC>` | `delay_mechanism=E2E` | The port that ptp4l uses |
| `phc-fh` | phc2sys instance | `cmdline_opts='-a -r -r'`, `domainNumber=24`, `uds_address=/var/run/ptp4l-ptp-fh` | Sets the system clock from the PHC |
| worker-0 | host | `clock_synchronization=ptp` | Starts the PTP services instead of NTP |

`tx_timestamp_timeout=50` gives the ice driver of the E810 more time to give a transmit timestamp. The 11.0 page names 50 ms and 700 ms as validated values.

`system ptp-instance-apply` sends the PTP configuration to every host. On a cluster with other PTP hosts, it restarts their PTP services.

## 3. Steps

1. Check that the PTP services run on worker-0.

   ```bash
   # On worker-0, as sysadmin.
   # Expected: ptp4l@ptp-fh and phc2sys@phc-fh are "loaded active running".
   systemctl list-units | grep -iE "ptp4l|phc2sys"
   ```

2. Check the lock to the grandmaster.

   ```bash
   # On worker-0, as sysadmin.
   # Expected: master_offset of a few nanoseconds, and gmPresent true.
   sudo pmc -u -b 0 -d 24 -f /etc/linuxptp/ptpinstance/ptp4l-ptp-fh.conf 'GET TIME_STATUS_NP'
   # Expected: gm.ClockClass 6, which means the grandmaster follows its primary time source.
   sudo pmc -u -b 0 -d 24 -f /etc/linuxptp/ptpinstance/ptp4l-ptp-fh.conf 'GET PARENT_DATA_SET' | grep -iE "clockClass|grandmasterIdentity"
   ```

3. Compare the PHC with the system clock.

   ```bash
   # On worker-0, as sysadmin.
   # Expected: a steady offset of about -37 s.
   sudo phc_ctl <FH_NIC> cmp
   ```

   The offset of 37 s is normal. The PHC counts International Atomic Time, and the system clock counts UTC. The difference between the two time scales is 37 s.

## 4. Check

The worker is ready for the gNB when all of these are true:

- `ptp4l@ptp-fh` and `phc2sys@phc-fh` run.
- `master_offset` stays at a few nanoseconds, and `gmPresent` is true.
- The PHC to system clock offset stays at about -37 s.

## 5. If it fails

| Symptom | Cause | Action |
|---|---|---|
| No ptp4l or phc2sys service | `clock_synchronization` was `ntp` at the unlock | See [04](04-worker-node.md), section 5 |
| `gmPresent false` | No PTP from the grandmaster on `<FH_NIC>` | Check the switch port, the cable and the PTP domain of the grandmaster |
| A large offset after a reboot of the grandmaster or the switch | The grandmaster gave a wrong time until it locked to its time source, and ptp4l followed that time | Restart ptp4l, wait about 30 s, then restart phc2sys. The commands follow this table |

```bash
# On worker-0, as sysadmin, after the grandmaster shows gm.ClockClass 6 again.
# Restart ptp4l. Expected: no output.
sudo systemctl restart ptp4l@ptp-fh
# About 30 s later, restart phc2sys. Expected: no output.
sudo systemctl restart phc2sys@phc-fh
# Expected: master_offset of a few nanoseconds.
sudo pmc -u -b 0 -d 24 -f /etc/linuxptp/ptpinstance/ptp4l-ptp-fh.conf 'GET TIME_STATUS_NP'
```

The RU also synchronises again after a reboot of the grandmaster. Check it as [06](06-radio-unit.md) shows.

## 6. Next

Configure the radio unit: [06. Radio unit](06-radio-unit.md).
