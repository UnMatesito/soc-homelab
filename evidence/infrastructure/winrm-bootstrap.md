# Windows WinRM bootstrap evidence

**Source:** Owner-provided terminal output. The command timestamp was not captured. This excerpt omits the Ansible password prompt and an unrelated Python DSA deprecation warning; no credential is recorded.

**Target:** `soc-windows` at `192.168.56.30`, Host-only network.

**Command:**

```sh
.venv/bin/ansible -i ansible/inventory/hosts.yml windows -m ansible.windows.win_ping --ask-pass
```

**Observed result:**

```text
soc-windows | SUCCESS => {
    "changed": false,
    "ping": "pong"
}
```

The owner also reported a successful TCP connection to port 5985 after restricting the Public WinRM firewall rule to source `192.168.56.1`. The Windows service output showed `AllowUnencrypted = false`, `Basic = false` and `Negotiate = true`. These observations support authenticated Host-only bootstrap only. They do not establish VPN operation or final firewall scope (FR-07, AC-04, AC-06 pending).
