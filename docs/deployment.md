# Deployment notes

## VM bootstrap observed so far

The owner reported installing the three VirtualBox VMs. The Linux VMs responded over SSH using temporary loopback-only NAT forwards. `soc-wazuh` also gained a Host-only address at `192.168.56.10/24`, and the owner reported a successful direct SSH connection to that address. See [Linux bootstrap evidence](../evidence/infrastructure/linux-bootstrap.md).

The Windows Server target is documented as Server 2025 Core in the specification, but its installed edition and license have not yet been captured as evidence. Windows Host-only address `192.168.56.30/24` and WinRM bootstrap are documented below. Host-only access to `soc-linux` at the planned `192.168.56.20/24` has not yet been verified.

## Controller dependencies

From the repository root, create a local virtual environment and install the pinned dependencies:

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r ansible/requirements.txt
.venv/bin/ansible-galaxy collection install -r ansible/requirements.yml
```

The controller currently has Python 3.14.10, ansible-core 2.22.1, pywinrm 0.5.0 and ansible.windows 3.9.2. The versions were verified locally on the controller. The virtual environment is ignored by Git.

## Windows WinRM bootstrap

The owner configured `soc-windows` with Host-only address `192.168.56.30/24`. Its existing WinRM HTTP listener uses TCP 5985. The Windows service reported `AllowUnencrypted = false` and `Basic = false`. The Public-profile inbound firewall rule `WINRM-HTTP-In-TCP-PUBLIC` was restricted to source `192.168.56.1` for bootstrap; a host TCP connection succeeded after the change.

Copy `ansible/inventory/hosts.example.yml` to the ignored `ansible/inventory/hosts.yml`, set `ansible_user` to the local administrator account, and keep the password out of files and command arguments. From the repository root, test the connection with:

```sh
.venv/bin/ansible -i ansible/inventory/hosts.yml windows -m ansible.windows.win_ping --ask-pass
```

The owner ran this command and received `ping: pong` with `changed: false`; see [bootstrap evidence](../evidence/infrastructure/winrm-bootstrap.md). This validates authenticated WinRM access over the Host-only network. It does not validate the final WireGuard path, final firewall restrictions, endpoint hardening or reproducible deployment. FR-07, AC-04, AC-05 and AC-06 remain pending overall.
