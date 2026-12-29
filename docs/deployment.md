# Deployment notes

## VM bootstrap observed so far

The owner reported installing the three VirtualBox VMs. The Linux VMs responded over SSH using temporary loopback-only NAT forwards. `soc-wazuh` also gained a Host-only address at `192.168.56.10/24`, and the owner reported a successful direct SSH connection to that address. See [Linux bootstrap evidence](../evidence/infrastructure/linux-bootstrap.md).

The Windows Server target is documented as Server 2025 Core in the specification, but its installed edition and license have not yet been captured as evidence. Windows Host-only address `192.168.56.30/24` and WinRM bootstrap are documented below. The owner confirmed direct SSH to `soc-linux` at `192.168.56.20`.

## Controller dependencies

From the repository root, create a local virtual environment and install the pinned dependencies:

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r ansible/requirements.txt
.venv/bin/ansible-galaxy collection install -r ansible/requirements.yml
```

The controller currently has Python 3.14.10, ansible-core 2.22.1, pywinrm 0.5.0 and ansible.windows 3.9.2. The versions were verified locally on the controller. The virtual environment is ignored by Git.

## Endpoint check shortcuts

The repository [Makefile](../Makefile) gives the bootstrap checks short, repeatable commands. Install GNU Make on the Host PC (Linux) if you want to use the shortcuts. The direct Ansible commands below work without Make.

From the repository root, run `make check-linux-endpoint`, `make check-windows-endpoint`, or `make check-wazuh-server` with the corresponding VM online and configured in the private inventory. Each prompts for the connection password. For Linux SSH with a key already available, append `LINUX_SSH_ARGS=` to either Linux target. The Wazuh server shortcut verifies bootstrap access over SSH.

## First Linux playbook

Merge the `linux` group from `ansible/inventory/hosts.example.yml` into the existing private `ansible/inventory/hosts.yml`. Set `ansible_user` to the account that successfully connected over SSH. Keep the existing Windows entry and use the same SSH authentication as in the manual test.

Run from the repository root with `soc-linux` online:

```sh
.venv/bin/ansible-playbook -i ansible/inventory/hosts.yml ansible/playbooks/verify-linux-bootstrap.yml --limit soc-linux
```

If manual SSH prompts for the Linux account password, append `--ask-pass` and enter the password at the prompt. If manual SSH uses a key, use the same SSH agent or supply the same key path with `--private-key`. Keep credentials out of the inventory and command arguments.

The play gathers facts from `soc-linux`, checks that Ansible can execute a Python module over SSH, and prints the hostname and OS version. It requires no privilege escalation and makes no configuration changes. Compare the reported identity with the VM console. Expect the play recap for `soc-linux` to show `changed=0`, `unreachable=0` and `failed=0`. Save the actual sanitized output for the Ansible learning checkpoint and AC-05.

### Warnings from the Linux run

- **Python interpreter discovery.** Ansible selected `/usr/bin/python3.12` on `soc-linux` to run modules. Installing another interpreter could change which path Ansible selects. Discovery worked in the recorded run. If a stable interpreter path is needed, verify it on the VM and set `ansible_python_interpreter` for that host in the private inventory. See [Ansible interpreter discovery](https://docs.ansible.com/ansible-core/2.22/reference_appendices/interpreter_discovery.html).
- **DSA deprecation.** The controller's Python dependencies emitted a warning about deprecated DSA support during Ansible startup. The warning text alone does not identify the key used for the SSH connection. The play completed successfully with both warnings present. See the [recorded Linux run](../evidence/infrastructure/linux-bootstrap.md#first-read-only-ansible-run).

## Windows WinRM bootstrap

The owner configured `soc-windows` with Host-only address `192.168.56.30/24`. Its existing WinRM HTTP listener uses TCP 5985. The Windows service reported `AllowUnencrypted = false` and `Basic = false`. The Public-profile inbound firewall rule `WINRM-HTTP-In-TCP-PUBLIC` was restricted to source `192.168.56.1` for bootstrap; a host TCP connection succeeded after the change.

Copy `ansible/inventory/hosts.example.yml` to the ignored `ansible/inventory/hosts.yml`, set `ansible_user` to the local administrator account, and keep the password out of files and command arguments. From the repository root, test the connection with:

```sh
.venv/bin/ansible -i ansible/inventory/hosts.yml windows -m ansible.windows.win_ping --ask-pass
```

The owner ran this command and received `ping: pong` with `changed: false`; see [bootstrap evidence](../evidence/infrastructure/winrm-bootstrap.md). This validates authenticated WinRM access over the Host-only network. It does not validate the final WireGuard path, final firewall restrictions, endpoint hardening or reproducible deployment. FR-07, AC-04, AC-05 and AC-06 remain pending overall.

## First manual WireGuard tunnel

Start with the Host PC (Linux) and `soc-linux` (FR-03 and AC-04). The controller's `vboxnet0` has `192.168.56.1/24`, and the preflight found no existing route for `10.10.10.0/24`. The guest's reported routes showed the Host-only subnet on `enp0s8` and no tunnel subnet overlap in the output provided.

Install the tools using the distribution package manager. On an Arch-based Host PC (Linux), run `sudo pacman -S wireguard-tools`. On Ubuntu, run `sudo apt update` followed by `sudo apt install wireguard`. Verify both installations with `wg --version`. See the [WireGuard installation guide](https://www.wireguard.com/install/).

The owner confirmed `wireguard-tools v1.0.20260223` on the Host PC (Linux) and `v1.0.20210914` on `soc-linux`. The controller's UFW output showed an active firewall with a default deny policy for incoming traffic and no allow rule for UDP 51820. The proposed inbound exception is limited to `vboxnet0`, source `192.168.56.20`, destination `192.168.56.1`, and UDP port `51820`.

| Machine | Tunnel address | Peer allowed IP | Peer endpoint |
|---|---|---|---|
| Host PC (Linux) | `10.10.10.1/32` | `10.10.10.20/32` | Learned from the guest's handshake |
| soc-linux | `10.10.10.20/32` | `10.10.10.1/32` | `192.168.56.1:51820` |

Generate a separate key pair locally on each machine. Exchange only public keys and keep private keys and full configurations outside the repository. Each peer's `AllowedIPs` contains the other machine's tunnel address. This gives the first test a host route in each direction.

Keep the VirtualBox console and existing Host-only SSH session open. Before bringing up the interfaces, verify that the controller's UDP listener will be reachable only from the authorized lab guest on the Host-only interface. Review any required firewall changes and get owner approval before applying them. Start the controller interface before the guest, then initiate traffic from the guest to `10.10.10.1` so the controller learns its endpoint.

Verify a recent handshake, SSH from the Host PC (Linux) to `10.10.10.20`, and continued access through the Host-only bootstrap path. Use `wg show <interface> latest-handshakes` for handshake evidence. Keep approved rollback steps ready to bring down both interfaces and revert any temporary firewall rules. Record actual results before automating the guest configuration. See the [WireGuard quick start](https://www.wireguard.com/quickstart/).

After confirming SSH over WireGuard and checking the Host-only recovery path, set `ansible_host` for `soc-linux` to `10.10.10.20` in the private inventory. Run `make check-linux-endpoint` to verify Ansible access over the tunnel. The owner recorded a successful run with zero changes. See the [WireGuard bootstrap evidence](../evidence/infrastructure/wireguard.md).

## Windows interactive SSH over WireGuard

First bring up the `soc-windows` WireGuard peer at `10.10.10.30` from the VirtualBox console. Verify a handshake and run `make check-windows-endpoint` against the tunnel address using the existing WinRM configuration. Keep the console available for recovery.

After WinRM works over WireGuard, use Windows OpenSSH Server for interactive PowerShell from the Host PC. Before starting the service, scope inbound TCP 22 to source `10.10.10.1` and destination `10.10.10.30` on the Windows WireGuard interface. Check for any broader SSH allow rule introduced during installation. Verify the server host key through the VM console before accepting it on the client.

Verify a PowerShell session over the VPN, confirm TCP 22 is blocked on the Host-only address, and repeat the WinRM check. Keep Ansible on WinRM HTTP with NTLM message encryption. Record those results for FR-07 and AC-06.
