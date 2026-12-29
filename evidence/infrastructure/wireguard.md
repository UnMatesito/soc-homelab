# WireGuard bootstrap evidence

## Host PC (Linux) to soc-linux

The owner's terminal output showed a WireGuard handshake timestamp of `1798511813` (`2026-12-29T02:36:53.000Z`). With the tunnel running, SSH from the Host PC (Linux) reached the Ubuntu 24.04.5 LTS login banner through both paths:

- WireGuard management at `10.10.10.20`.
- Host-only recovery at `192.168.56.20`.

The evidence omits the peer public key and unrelated login-banner details.

After setting the private inventory address for `soc-linux` to `10.10.10.20`, the owner ran `make check-linux-endpoint`. Fact gathering, module execution, and the hostname and OS report all succeeded over WireGuard:

```text
soc-linux : ok=3 changed=0 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
```

The controller emitted the DSA deprecation warning, and Ansible discovered `/usr/bin/python3.12` on the guest. The run completed with both warnings present.

## Host PC (Linux) to soc-windows

The owner installed the Windows tunnel service over Host-only WinRM. The installation command returned exit code `0`, and the immediate service check showed `StartPending`. The subsequent ping from Windows to `10.10.10.1` received one reply with 0% packet loss and a reported round trip of 1 ms.

The Host PC reported both peers' allowed IPs: `10.10.10.20/32` for Linux and `10.10.10.30/32` for Windows. The Windows peer reported a handshake timestamp of `1798554830` (`2026-12-29T14:33:50.000Z`). The Linux peer reported `0` in this capture. Peer public keys are omitted.

These observations support FR-03 and AC-04. See the [deployment notes](../../docs/deployment.md#first-manual-wireguard-tunnel).

The first `make check-windows-endpoint` run against `10.10.10.30` timed out connecting to TCP 5985 before WinRM authentication. The observed handshake and ICMP reply establish tunnel connectivity. The TCP timeout alone does not identify whether a firewall rule, listener binding, or a subsequent connectivity issue caused the failure.

The owner then created and enabled `SOC-WinRM-WireGuard` for inbound TCP 5985 from `10.10.10.1` to `10.10.10.30` on the Windows WireGuard interface. The retry of `make check-windows-endpoint` with `soc-windows` using `10.10.10.30` succeeded:

```json
{
  "changed": false,
  "ping": "pong"
}
```

### Interactive Windows SSH

The owner disabled the default `OpenSSH-Server-In-TCP` allow rule, added `SOC-SSH-WireGuard` for inbound TCP 22 from `10.10.10.1` to `10.10.10.30` on `wg-soc`, and set Windows PowerShell as the default OpenSSH shell. The setup output showed `sshd` running with startup type `Manual` and returned the ED25519 host-key fingerprint over WinRM for comparison at first login.

The owner reported that the interactive PowerShell login on `10.10.10.30`, the blocked SSH check on `192.168.56.30`, and the follow-up WinRM check all behaved as expected. The raw outputs for those three follow-up checks were not captured here.

These results support FR-07, AC-04, and AC-06. Startup after reboot, final Host-only WinRM restrictions, and the remaining hardening checks are pending.

## Host PC (Linux) to soc-wazuh

The owner reported the Wazuh VM peer's handshake timestamp as `1798556703` (`2026-12-29T15:05:03.000Z`). SSH to `10.10.10.10` reached an interactive Ubuntu 24.04.5 LTS login. The SSH client reported that the server key matched the previously known Host-only and loopback bootstrap entries. The peer key and unrelated login-banner details are omitted.

The owner then ran `make check-wazuh-server` for the VPN inventory entry. Fact gathering, module execution, and the Ubuntu 24.04 report succeeded:

```text
soc-wazuh : ok=3 changed=0 unreachable=0 failed=0 skipped=0 rescued=0 ignored=0
```

The run completed with the controller's DSA deprecation warning and the guest's Python interpreter discovery warning. The owner also confirmed that a fresh SSH connection to the Host-only address `192.168.56.10` worked while the tunnel was up. These results support FR-03 and AC-04. Automated guest configuration and final management access restrictions remain pending.
