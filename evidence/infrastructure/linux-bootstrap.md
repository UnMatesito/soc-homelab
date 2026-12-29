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

### Read-only Ansible run

The owner ran `make check-wazuh-server` against `soc-wazuh` over Host-only SSH. The play gathered facts, verified module execution, and reported `soc-wazuh reports Ubuntu 24.04.`

```text
soc-wazuh : ok=3 changed=0 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
```

The output included the controller's DSA deprecation warning and an interpreter discovery warning for `/usr/bin/python3.12` on the VM.

## soc-linux

The owner reported SSH access to `soc-linux` through a temporary forwarding rule on host port `2223`. The VM returned:

```text
soclinux@soc-linux:~$ hostname && ip -br address
soc-linux
lo               UNKNOWN        127.0.0.1/8 ::1/128
enp0s3           UP             10.0.2.15/24
```

The owner later confirmed successful direct SSH from the host to `192.168.56.20`. No updated interface output has been captured. Both VMs showing `10.0.2.15` is consistent with their separate NAT networks.

### First read-only Ansible run

The owner ran [the bootstrap verification playbook](../../ansible/playbooks/verify-linux-bootstrap.yml) against `soc-linux` over Host-only SSH. The first attempt reached the SSH service but failed authentication. The retry with `--ask-pass` gathered facts, verified module execution, and reported `soc-linux reports Ubuntu 24.04.`

```text
soc-linux : ok=3 changed=0 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
```

The retry discovered `/usr/bin/python3.12` and emitted a Python interpreter discovery warning. The controller also emitted a DSA deprecation warning. Both appeared on the successful run.

**Requirement status:** The owner confirmed initial Host-only SSH access and successful read-only Ansible execution on both Linux VMs. This supports AC-05. Clean-state reproducibility remains pending. See the [WireGuard evidence](wireguard.md) for subsequent VPN checks (FR-03 and AC-04).
