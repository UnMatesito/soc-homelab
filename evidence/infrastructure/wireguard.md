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

This observation supports FR-03 and AC-04. The remaining peers, automated guest configuration, and verification of final management restrictions and recovery access are pending. See the [deployment notes](../../docs/deployment.md#first-manual-wireguard-tunnel).
