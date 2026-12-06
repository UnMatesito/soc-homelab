# Linux VM bootstrap evidence

**Source:** Owner-provided terminal output and confirmations. The address output below is excerpted to show IPv4 fields; IPv6 addresses and interface metrics were omitted. Exact command timestamps were not captured. These are bootstrap observations, not evidence that Wazuh or WireGuard is operating.

## soc-wazuh

The owner reported successful SSH access through the temporary loopback-only NAT forwarding rule (`127.0.0.1:2222` to guest TCP 22). After adding a Host-only adapter and Netplan configuration, the VM returned:

```text
socwazuh@soc-wazuh:~$ ip -br address
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp0s3           UP             10.0.2.15/24
enp0s8           UP             192.168.56.10/24
```

The owner then reported a successful SSH connection from the host to `192.168.56.10`. The Netplan file initially produced a permissions warning; the owner was instructed to set root ownership and mode `600`, but the corrected permissions have not yet been observed.

## soc-linux

The owner reported SSH access to `soc-linux` through a temporary forwarding rule on host port `2223`. The VM returned:

```text
soclinux@soc-linux:~$ hostname && ip -br address
soc-linux
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp0s3           UP             10.0.2.15/24
```

No owner-provided output yet verifies the planned Host-only address `192.168.56.20/24` or direct SSH to it. Both VMs showing `10.0.2.15` is consistent with their separate NAT networks.

**Requirement status:** Initial Linux access is partially validated. FR-03, AC-04 and AC-05 remain pending until Host-only, WireGuard and reproducibility checks are complete.
