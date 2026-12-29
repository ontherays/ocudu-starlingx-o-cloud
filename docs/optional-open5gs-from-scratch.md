# Optional: Open5GS from scratch

## 1. Goal

Install an Open5GS v2.8.0 5G core on a new server, with the files of [open5gs](../open5gs/README.md). At the end, the core meets [07](07-core-network.md) and holds the subscriber of your SIM.

## 2. Before you start

- The core host runs CentOS Stream 9, as the tested core host did. For another distribution, follow the [Open5GS build guide](https://open5gs.org/open5gs/docs/guide/02-building-open5gs-from-sources/).
- The core host has an address on the management network of the worker ([07](07-core-network.md)). This address is `<AMF_IP>`, for N2 and for N3.
- `<N6_NIC>` is the core host NIC with the route to the internet.
- You have the IMSI, K and OPc of your SIM.
- A copy of this repository is on the core host. To get it, run `git clone https://github.com/ontherays/ocudu-starlingx-o-cloud.git` there. Without internet access, copy the folder from another host with `scp -r`.
- firewalld is inactive, as on the tested core host. If it is active, it must pass SCTP port 38412, UDP port 2152 and the traffic of `ogstun`. The [firewalld documentation](https://firewalld.org/documentation/) gives the commands.

The dnf commands are the commands of the tested core host. If dnf cannot find a package, enable the repository that has it.

All steps run on the core host as root.

## 3. Steps

1. Load the SCTP module now and at each boot. N2 uses SCTP.

   ```bash
   # Expected: a line that starts with "sctp".
   modprobe sctp && lsmod | grep -w sctp
   # Expected: no output.
   echo sctp > /etc/modules-load.d/sctp.conf
   ```

2. Install the build tools and the libraries.

   ```bash
   # Expected: each command ends with "Complete!".
   dnf install -y ninja-build cmake gcc flex bison git gnutls-devel lksctp-tools-devel openssl-devel
   dnf install -y meson libgcrypt-devel libidn-devel libmicrohttpd-devel libnghttp2-devel \
     libtalloc-devel libyaml-devel mongo-c-driver-devel libcurl-devel
   ```

3. Create `/etc/yum.repos.d/mongodb-org-8.0.repo` with this content.

   ```ini
   [mongodb-org-8.0]
   name=MongoDB Repository
   baseurl=https://repo.mongodb.org/yum/redhat/9/mongodb-org/8.0/x86_64/
   gpgcheck=1
   enabled=1
   gpgkey=https://pgp.mongodb.com/server-8.0.asc
   ```

4. Install MongoDB.

   ```bash
   # Install the server, the shell and the tools. Expected: "Complete!".
   dnf install -y mongodb-org
   ```

5. In `/etc/mongod.conf`, add the cache limit under `storage:`. Keep `net.bindIp: 127.0.0.1`.

   ```yaml
   storage:
     wiredTiger:
       engineConfig:
         cacheSizeGB: 1
   ```

6. Start MongoDB.

   ```bash
   # Start MongoDB now and at each boot. Expected: no output.
   systemctl enable --now mongod
   # Expected: active
   systemctl is-active mongod
   ```

7. Build and install Open5GS v2.8.0.

   ```bash
   # Download the source. Expected: the last line has "Resolving deltas: 100%".
   git clone https://github.com/open5gs/open5gs /opt/open5gs
   # Expected: "HEAD is now at ...".
   cd /opt/open5gs && git checkout v2.8.0
   # Configure the build. Expected: the last line has "Found ninja".
   meson setup build --prefix=/usr/local
   # Compile. Expected: the last line has "Linking target".
   ninja -C build
   # Install the programs to /usr/local/bin and the libraries to /usr/local/lib64.
   ninja -C build install
   # Let the programs find their libraries. Expected: no output.
   echo /usr/local/lib64 > /etc/ld.so.conf.d/open5gs.conf && ldconfig
   # Expected: v2.8.0
   /usr/local/bin/open5gs-amfd -v 2>&1 | head -1
   ```

8. Install the UE tunnel unit [open5gs-tun.service](../open5gs/open5gs-tun.service). It creates `ogstun` with 10.45.0.1/16 before the UPF starts.

   ```bash
   # In the folder of this repository.
   cp open5gs/open5gs-tun.service /etc/systemd/system/open5gs-tun.service
   # Create ogstun now and at each boot. Expected: no output.
   systemctl daemon-reload && systemctl enable --now open5gs-tun
   # Expected: "ogstun ... 10.45.0.1/16".
   ip -br addr show ogstun
   # Expected: "qlen 10000".
   ip link show ogstun | grep -o 'qlen [0-9]*'
   ```

9. Install the configuration [all_open5gs.yaml](../open5gs/all_open5gs.yaml). It sets PLMN 00101, TAC 1, slice SST 1 and the UE pool 10.45.0.0/16.

   ```bash
   # In the folder of this repository.
   # Create the configuration and log folders. Expected: no output.
   mkdir -p /etc/open5gs /var/log/open5gs
   cp open5gs/all_open5gs.yaml /etc/open5gs/all_open5gs.yaml
   ```

10. Open `/etc/open5gs/all_open5gs.yaml` in an editor. Replace `192.168.204.110` with `<AMF_IP>` on the `ngap` line and on the `gtpu` line.
11. Check the configuration and set the SELinux labels.

    ```bash
    # Expected: <AMF_IP> on the ngap and gtpu lines, 127.0.0.7 on the pfcp lines, and loopback addresses on the other lines.
    grep -nE 'address' /etc/open5gs/all_open5gs.yaml
    # Check that each file of the configuration exists. Expected: all-present
    grep -oE '/usr/local/[^ "]+' /etc/open5gs/all_open5gs.yaml | sort -u | xargs ls >/dev/null && echo all-present
    # Set the default SELinux labels. Expected: a list of changed files, or no output.
    restorecon -Rv /etc/open5gs /var/log/open5gs /usr/local/bin
    ```

12. Install the unit [open5gs@.service](../open5gs/open5gs@.service), and start the network functions.

    ```bash
    # In the folder of this repository.
    cp open5gs/open5gs@.service /etc/systemd/system/open5gs@.service
    # Expected: no output.
    systemctl daemon-reload
    # Start each function in this order, now and at each boot. Expected: no output.
    for nf in nrfd scpd udrd udmd ausfd pcfd bsfd nssfd amfd smfd upfd; do systemctl enable --now open5gs@$nf; sleep 1; done
    ```

13. Install the N6 forwarding script [n6-forwarding.sh](../open5gs/n6-forwarding.sh) and its unit [n6-forwarding.service](../open5gs/n6-forwarding.service). Set `N6_NIC` at the top of the installed script.

    ```bash
    # In the folder of this repository.
    cp open5gs/n6-forwarding.sh /usr/local/sbin/n6-forwarding.sh
    chmod 0755 /usr/local/sbin/n6-forwarding.sh
    cp open5gs/n6-forwarding.service /etc/systemd/system/n6-forwarding.service
    ```

14. Open `/usr/local/sbin/n6-forwarding.sh` in an editor and set `N6_NIC`. Then start the unit.

    ```bash
    # Set the forwarding now and at each boot. Expected: no output.
    systemctl daemon-reload && systemctl enable --now n6-forwarding
    ```

15. Add the subscriber of your SIM with [add-subscriber.sh](../open5gs/add-subscriber.sh). The script asks for K and OPc and does not show them.

    ```bash
    # In the folder of this repository.
    # Expected: "Subscribers with IMSI <IMSI>: 1 (expected: 1)."
    bash open5gs/add-subscriber.sh <IMSI>
    ```

## 4. Check

```bash
# Expected: "0 loaded units listed".
systemctl --no-pager --state=failed list-units 'open5gs@*'
# Expected: a line with LPORT 38412 (the AMF).
cat /proc/net/sctp/eps
# Expected: <AMF_IP>:2152 (GTP-U) and 127.0.0.7:8805 (PFCP).
ss -lnup | grep -E ':2152|:8805'
# Expected: "PFCP associated [127.0.0.7]:8805".
grep -h 'PFCP associated' /var/log/open5gs/smfd.log | tail -1
# Expected: 1
cat /proc/sys/net/ipv4/ip_forward
# Expected: the two FORWARD rules and the MASQUERADE rule for 10.45.0.0/16, each one time.
iptables -S FORWARD | grep 10.45; iptables -t nat -S POSTROUTING | grep 10.45
```

## 5. If it fails

| Symptom | Cause | Action |
|---|---|---|
| `mongod` does not start | SELinux blocks it | Run `ausearch -m avc -ts recent \| tail -5`. Lines with `mongod` show the denial |
| A unit `open5gs@...` fails | A wrong path or address in the configuration | Read `/var/log/open5gs/<name>.log` |
| No LPORT 38412 line | The sctp module is not loaded, or `amfd` does not run | Do step 1 again, then check `open5gs@amfd` |

## 6. Next

Check the core against [07. Core network](07-core-network.md).
