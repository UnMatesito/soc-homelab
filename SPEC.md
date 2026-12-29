# SOC Homelab — Project Specification

**Status:** Approved scope; implementation and validation pending.

## 1. Purpose

Build a personal, reproducible Security Operations Center (SOC) laboratory that demonstrates practical SOC Analyst L1 skills through security monitoring, alert triage, investigation, mitigation and documented evidence. The project is inspired by the Security and Network Privacy (SyPeR) practical assignment 6 at Universidad Nacional de La Plata (UNLP), but uses independently owned infrastructure. It is not professional employment or a formal certification.

Deliver one completed public GitHub repository (`soc-homelab`), not a product roadmap, MVP or series of releases. All repository documentation and code comments must be in English. Prefer clear, small implementations over abstractions and feature growth.

## 2. Scope

- Native Wazuh all-in-one deployment (Manager, Indexer and Dashboard) on a dedicated Ubuntu Server VM.
- One Ubuntu Server endpoint and one Windows endpoint, each with a Wazuh agent.
- VirtualBox networking and WireGuard administrative access. Use SSH for Linux, WinRM over HTTP with NTLM message encryption for Windows Ansible tasks, and OpenSSH with a PowerShell shell for interactive Windows administration.
- Ansible configuration after manual VM creation and minimal management bootstrap.
- Linux SSH/PAM hardening, Fail2Ban, IPv4/IPv6 SSH GeoIP filtering and logging.
- Windows Firewall, Microsoft Defender, account separation and audit policies.
- Authentication logs, Windows event channels, file integrity monitoring (FIM), Security Configuration Assessment (SCA), vulnerability detection and native Wazuh rules; custom rules/decoders only for GeoIP as needed.
- Seven SOC investigations, three cross-cutting assessments, genuine sanitized evidence and a lightweight GitHub Actions validation workflow.

**Out of scope:** Docker, Tailscale, Kubernetes, Terraform, cloud deployment, Active Directory, Sysmon, Suricata, YARA, external threat intelligence feeds, SOAR, Wazuh Active Response, high availability, custom dashboards or applications, malware execution, external targets and automated production deployment. Do not add unrelated tools or features.

## 3. Architecture and resources

| Node | OS | vCPU | RAM (GiB) | Dynamic disk | Purpose |
|---|---|---:|---:|---:|---|
| Host PC (Linux) | Linux | shared | reserve ~4 | existing | VirtualBox, Ansible controller, Git, browser, WireGuard |
| soc-wazuh | Ubuntu Server 24.04 LTS | 4 | 8 | 80 GB | Native Wazuh central services |
| soc-linux | Ubuntu Server 24.04 LTS | 2 | 2 | 25 GB | Linux monitored endpoint |
| soc-windows | Windows Server 2025 Core | 2 | 4 | 64 GB | Windows monitored endpoint |

No Wazuh agent or central components are installed on the physical host. Confirm the Windows Server 2025 edition and license, feature-dependent virtual TPM/Secure Boot support, disk capacity and exact compatible dependency versions before deployment. Use a legitimate supported installation; do not bypass licensing or hardware requirements. The planned 64 GB disk exceeds Microsoft's 32 GB minimum for Server Core; actual free space still needs verification. Manage Server Core locally through PowerShell or SConfig rather than assuming a desktop GUI. See [Microsoft's hardware requirements](https://learn.microsoft.com/en-us/windows-server/get-started/hardware-requirements) and [Server Core installation options](https://learn.microsoft.com/en-us/windows-server/get-started/install-options-server-core-desktop-experience).

The physical host has a Ryzen 5 5600G and 16 GB RAM. The proposed allocation requires approximately 18 GiB including host reserve, before GPU reservation and overhead. Operate endpoints alternately for most work. Validate concurrent monitoring only when sufficient real resources are available; otherwise record AC-20 as blocked until capacity is available. Do not silently lower Wazuh or Windows below supported requirements to force concurrency. A smaller experimental allocation may be evaluated only with explicit owner approval and documented limitations. Verify available storage and memory before starting VMs.

```mermaid
flowchart TD
    H["Host PC (Linux): Ansible / browser / Git"] --> V["WireGuard management VPN"]
    V -->|SSH| S["soc-wazuh: Manager / Indexer / Dashboard"]
    V -->|SSH| L["soc-linux: Wazuh agent"]
    V -->|"WinRM HTTP + NTLM / interactive SSH"| W["soc-windows: Wazuh agent"]
    L -->|Agent events / enrollment| S
    W -->|Agent events / enrollment| S
```

## 4. Network design

Each VM has a NAT adapter for outbound updates and a Host-only adapter for the lab underlay. No inbound NAT forwarding or bridged exposure is required. Use the following proposed addressing, adjusting only with owner approval if a subnet conflicts:

| Node | Host-only | WireGuard |
|---|---|---|
| Host | 192.168.56.1 | 10.10.10.1 |
| soc-wazuh | 192.168.56.10 | 10.10.10.10 |
| soc-linux | 192.168.56.20 | 10.10.10.20 |
| soc-windows | 192.168.56.30 | 10.10.10.30 |

Host-only network: 192.168.56.0/24; WireGuard: 10.10.10.0/24. Host is the management hub, with a peer for each VM and narrowly scoped AllowedIPs. No full-tunnel routing or inter-peer forwarding is needed. Agent traffic uses Host-only; administrative traffic uses WireGuard after bootstrap. Host-only is not a strong trust boundary; restrict services by interface/source and verify actual connectivity. Keep the VirtualBox console available for recovery.

| Source | Destination | Protocol/port | Purpose |
|---|---|---|---|
| Host VPN IP | Linux VMs VPN IPs | TCP 22 | SSH |
| Host VPN IP | Windows VPN IP | TCP 5985 | WinRM HTTP with NTLM message encryption |
| Host VPN IP | Windows VPN IP | TCP 22 | Interactive PowerShell over OpenSSH |
| Host VPN IP | Wazuh VPN IP | TCP 443 | Dashboard HTTPS |
| Endpoint underlay IPs | Wazuh underlay IP | TCP 1514 | Agent communication |
| Endpoint underlay IPs | Wazuh underlay IP | TCP 1515 | Agent enrollment; restrict after enrollment where feasible |
| VM underlay peers | Host underlay IP | UDP 51820 | WireGuard tunnel; permit return traffic |
| Wazuh local components | Wazuh local components | TCP 55000, 9200 | API and indexer; no unnecessary remote access |

Use a temporary narrowly scoped bootstrap management path over Host-only. Verify VPN handshake and SSH/WinRM through the tunnel before removing bootstrap access. Final WinRM uses HTTP only inside WireGuard, with NTLM message encryption and firewall access limited to the authorized host VPN IP; never enable Basic authentication over HTTP or allow unencrypted WinRM messages. Do not expose SSH, WinRM, dashboard or SIEM APIs to the public internet. For services that use TLS, use trusted lab certificates (or an explicitly trusted lab CA), not disabled certificate verification as a final configuration. Protect agent enrollment secrets and restrict communication to expected endpoints. Confirm IPv4 and IPv6 firewall behavior independently.

GeoIP tests require a separate controlled test path: management via VPN is exempt, while a narrowly scoped temporary SSH test path must actually traverse the GeoIP filter. Private NAT/Host-only/VPN addresses are not public geographic locations. Use isolated lab-only synthetic source addresses or test fixtures, with no routing of spoofed traffic to external networks. Ensure an integration test exercises the real firewall for IPv4 and IPv6; distinguish synthetic GeoIP classification from real geographic origin. Remove temporary test paths and restore final hardening after tests.

## 5. Technology and dependency policy

Use Wazuh native supported all-in-one installation, VirtualBox, Ubuntu 24.04 LTS, Windows Server 2025 Core, Ansible, WireGuard, OpenSSH, WinRM HTTP with NTLM message encryption, PAM/libpam-pwquality, Fail2Ban, iptables/ip6tables, Windows Defender/Firewall/Event Log, Bash, PowerShell, YAML/Jinja2, Git/GitHub and GitHub Actions. MITRE ATT&CK is a classification reference; CIS Benchmarks/SCA are assessment references, not a claim of certification.

Before installation, consult official documentation for the selected versions and record tested versions and installation sources in `docs/deployment.md` and dependency manifests. Pin compatible Wazuh and Ansible dependencies rather than inventing version numbers or relying on floating latest versions. Use only necessary Ansible collections (e.g., Windows management and any required POSIX modules) and Python dependencies including the selected WinRM client. Use official packages and verify installer authenticity when supported. Do not duplicate third-party installation code unnecessarily. Proposed license: MIT for original repository code only; preserve third-party licensing and attribution, and do not redistribute course materials or proprietary content without permission.

## 6. Functional and security requirements

| ID | Requirement |
|---|---|
| FR-01 | Deploy and verify Wazuh Manager, Indexer and Dashboard as native services on soc-wazuh; change initial credentials securely. |
| FR-02 | Install/enroll Linux and Windows agents with unique names; verify agent status and endpoint-attributed events. |
| FR-03 | Configure WireGuard on host and VMs; automate VM configuration and document host bootstrap. Restrict administrative services to authorized VPN sources. |
| FR-04 | Apply Linux SSH hardening and PAM password policy; verify effective configuration and access. |
| FR-05 | Configure Fail2Ban for Linux SSH; demonstrate temporary blocking and subsequent recovery. |
| FR-06 | Implement persistent SSH GeoIP IPv4/IPv6 filtering using a documented country range source (e.g., IPdeny), with explicit VPN exception, rate-limited logs and custom Wazuh detection. |
| FR-07 | Configure Windows Firewall, Defender, account separation, password and audit policies. Restrict encrypted WinRM and interactive OpenSSH with a PowerShell shell to the authorized Host PC over WireGuard. |
| FR-08 | Collect Linux authentication/firewall logs and Windows Security, System and Defender Operational channels. |
| FR-09 | Enable FIM on dedicated test directories on both endpoints; validate creation, modification and deletion. |
| FR-10 | Capture baseline and post-hardening SCA; explain deviations and applicable checks. |
| FR-11 | Review actual vulnerability findings for both endpoints and document remediation availability and prioritization. |
| FR-12 | Complete seven evidence-backed investigations, including manual triage, mitigation and simulated escalation decisions. |
| FR-13 | Provide reproducible Ansible playbooks, validation tasks, example inventory and lightweight CI. |
| FR-14 | Publish English documentation and sanitized genuine evidence linked to requirements and investigations. |

### 6.1 Linux controls

On monitored Linux endpoint: disable direct root login and empty passwords, set MaxAuthTries=3 and LoginGraceTime=30, restrict AllowUsers to explicitly authorized accounts. Use PAM with minimum effective password length 12 and at least three character classes; account for password quality credits and verify actual enforcement. Use separate administrative and test accounts. Final administrative SSH uses keys; any password-based test authentication is limited to the designated lab scenario and removed afterward. Validate `sshd -t` and effective settings before reload, keep an existing session and console recovery available. Apply appropriate base SSH hardening on the Wazuh VM as well; do not impose endpoint-specific GeoIP tests on the central server.

Fail2Ban must use the actual SSH log backend, have a documented retry threshold, find time and ban duration, and demonstrate real ban/unban behavior. Choose conservative lab defaults during implementation and record them. Do not confuse a Wazuh alert with a Fail2Ban action; they operate independently.

GeoIP: use maintainable IPv4/IPv6 country sets and documented rule ordering; allow established/related connections as appropriate, authorized VPN administration and permitted test sources, then log/drop unauthorized SSH attempts. Avoid blanket private-network bypasses that defeat the tests. Persist firewall configuration, validate syntax, preserve recovery access and document list provenance/date and refresh procedure. No scheduled updater is required. GeoIP is approximate, not identity verification, and an IP classified outside Argentina does not by itself indicate malicious activity.

### 6.2 Windows controls

On Server Core, use PowerShell or SConfig for local administration. Enable Windows Firewall and Defender, keep supported updates applied, separate standard and administrative accounts, configure local password and audit policies appropriate to the edition, and scope WinRM HTTP on TCP 5985 to authorized management sources. Use NTLM for local accounts and require WinRM message encryption, including in Ansible (`ansible_winrm_transport: ntlm` and `ansible_winrm_message_encryption: always`); do not enable Basic authentication over HTTP or `AllowUnencrypted`. The final management path runs inside WireGuard. See [Ansible's WinRM encryption guidance](https://docs.ansible.com/projects/ansible/latest/os_guide/windows_winrm.html). Configure Windows Security log auditing for successful/failed logons and account/group management; collect Defender Operational and System channels as appropriate. Use safe test directories for FIM. Do not disable Defender or firewall to simplify automation. Use the harmless EICAR test file only in the isolated lab; do not run real malware.

### 6.3 Monitoring and detection

Use native Wazuh rules except the GeoIP detection family. Collect actual authentication logs (journal or auth.log as appropriate), firewall logs and Windows channels. Avoid duplicate ingestion. Configure FIM and confirm relevant agent settings and SCA policies are supported on the chosen versions. Distinguish raw events from generated alerts: not every event triggers a rule. Document collection evidence if a successful authentication does not create an alert; do not fabricate one.

Custom GeoIP detection: firewall emits a stable rate-limited prefix; Wazuh collects and decodes the event (custom decoder only if necessary); a custom rule matches the actual event and produces a justified alert level. Validate positive IPv4/IPv6 samples and negative/unrelated samples with `wazuh-logtest`, then verify actual dashboard alerts from controlled firewall tests. Record source, destination, rule ID and log fields where available. Avoid unsupported MITRE mappings or claiming compromise from a blocked connection.

## 7. Ansible automation

Manual prerequisites: create VMs, install operating systems, configure initial network/management access, create initial administrative credentials, establish SSH and WinRM HTTP with NTLM message encryption over the isolated Host-only network, and install controller dependencies. Document these steps. Subsequent configuration is automated; controller-side WireGuard bootstrap may remain manual and documented. The owner should manually explore each key service before converting the configuration into automation.

Roles:

| Role | Responsibility |
|---|---|
| linux_base | Base packages, hostnames, users and services |
| windows_base | Base Windows configuration and users |
| wireguard | OS-specific tunnel configuration |
| wazuh_server | Guarded native all-in-one deployment and central settings |
| wazuh_agent | OS-specific installation and enrollment |
| linux_hardening | SSH, PAM and Fail2Ban |
| windows_hardening | Defender, firewall, accounts and audit policies |
| geoip | Linux firewall country sets and logging |
| monitoring | Agent log/FIM settings and central GeoIP detection deployment |

Use separate Linux/Windows tasks and targeted inventory groups. Use native modules where practical, handlers, templates, variables and Ansible Vault or external secret inputs. Guard installers/enrollment with reliable state checks; never rerun destructive installers as normal convergence. Treat intentional one-time actions separately from recurring configuration. Ensure idempotence on a second run, explaining legitimate exceptions such as package updates or external range changes. Avoid duplicate authoritative configurations across roles. Validate and restart/reload services only when appropriate.

Playbooks in execution order:
1. `bootstrap.yml`: baseline OS configuration using initial access.
2. `networking.yml`: VPN setup, connectivity verification and safe transition to VPN inventory.
3. `deploy-wazuh.yml`: central services and secure dashboard access.
4. `configure-endpoints.yml`: agent deployment, monitoring and hardening; capture initial SCA before applying hardening through a documented checkpoint/tag or staged invocation.
5. `validate.yml`: read-only checks wherever possible for connectivity, services, agents and controls.

`site.yml` orchestrates configuration after initial access. Use explicit checkpoints or separate invocations for transport changes, baseline SCA and human-approved risky actions. Do not claim an unattended one-command deployment if these prerequisites remain. Allow per-host runs when memory prevents simultaneous VMs. Example commands (from `ansible/`, after prerequisites):

```sh
ansible-playbook -i inventory/hosts.yml site.yml
ansible-playbook -i inventory/hosts.yml playbooks/validate.yml
```

## 8. SOC investigations

All scenarios are authorized, controlled lab simulations. The owner performs the investigations and records genuine observations. Each report includes scenario, asset, timestamp/time zone, log source, actual rule ID/description/level if any, relevant fields and timeline, MITRE technique where justified, analyst severity/confidence, classification, mitigation, close/monitor/escalate decision, evidence links and conclusions. Simulated CSIRT escalation is documented, not sent to a real organization. Distinguish expected behavior, actual observations and interpretation.

| ID | Scenario | Required validation |
|---|---|---|
| INV-001 | Linux authentication | Successful and failed SSH events attributed to the correct host and user. |
| INV-002 | SSH brute force and mitigation | Controlled repeated failures; compare individual and correlated alerts where emitted, verify Fail2Ban ban and recovery; T1110 where appropriate. |
| INV-003 | GeoIP unauthorized access | Permitted/denied IPv4 and IPv6 test origins, firewall logs, custom detection and management exception. |
| INV-004 | File integrity | Create, change and delete test files on Linux and Windows; verify FIM events on both. |
| INV-005 | Windows authentication | Successful/failed test logons; inspect Security event IDs 4624/4625 and context. |
| INV-006 | Defender detection | Harmless EICAR detection/quarantine, Defender event and Wazuh ingestion; investigate and clean up. |
| INV-007 | Account management | Create a local test account, inspect event 4720 and applicable group membership events; clean up accounts/groups. |

Cross-cutting assessments:
- ASSESS-001: Review real CVEs across Linux and Windows, at least three if available. Record CVE, package/version, severity, fix availability, relevance and remediation priority. If fewer exist, document the actual result rather than creating vulnerable systems or inventing findings.
- ASSESS-002: Compare baseline/post-hardening SCA per supported endpoint; document at least three genuine deviations if present, affected checks, remediation and residual findings. Do not equate different policy versions or claim full CIS compliance.
- ASSESS-003: Verify both agents and distinguish events by host, including a simultaneous active-agent check when resources permit.

## 9. Repository layout

```text
soc-homelab/
  README.md
  SPEC.md
  AGENTS.md
  LICENSE
  .gitignore
  .ansible-lint
  .yamllint
  .github/workflows/ci.yml
  ansible/
    ansible.cfg
    requirements.yml
    requirements.txt
    site.yml
    inventory/
      hosts.example.yml
      group_vars/
    playbooks/
      bootstrap.yml
      networking.yml
      deploy-wazuh.yml
      configure-endpoints.yml
      validate.yml
    roles/                 # roles listed in section 7
  detections/
    geoip_rules.xml
    geoip_decoders.xml      # only if required
  docs/
    architecture.md
    deployment.md
    security-assessment.md
    diagrams/
  investigations/
    01-linux-authentication.md
    02-ssh-brute-force.md
    03-geoip-blocking.md
    04-file-integrity.md
    05-windows-authentication.md
    06-windows-defender.md
    07-account-management.md
  evidence/
    infrastructure/
    automation/
    assessments/
    investigations/
  scripts/
    bootstrap-linux.sh      # only if useful
    bootstrap-windows.ps1   # only if useful
```

Create files only when needed and populated; avoid scaffolding empty folders. `SPEC.md` is the requirements source of truth; `AGENTS.md` governs agent behavior. `README.md` is recruiter-facing: concise overview, architecture, stack, investigation links, genuine evidence, deployment entry point, skills demonstrated and limitations. Do not add roadmap/changelog or duplicate specifications. Use relative links. Keep actual inventory and secrets out of version control; provide safe example values.

## 10. CI and evidence

One GitHub Actions workflow for pushes and pull requests runs YAML lint, Ansible lint and syntax checks with pinned dependencies and a safe example inventory. It must not connect to the lab, deploy infrastructure, receive real credentials or require privileged runners. Passing CI is static validation, not proof of runtime behavior. Run actual validation separately in the lab.

Evidence includes real dashboard screenshots with host/time/rule details, sanitized alert JSON and logs, agent statuses, WireGuard handshakes (no private keys), Ansible play recaps and second-run results, effective firewall/SSH/PAM settings, Fail2Ban block evidence, before/after SCA, CVE reports, investigation reports and successful CI. Link evidence to requirement IDs. Preserve timestamps and event relationships during redaction. Do not publish secrets, private keys, credentials, tokens, private certificate material, institutional infrastructure or third-party personal data. Do not fabricate or present sample data as observed evidence. Review Git history before publication.

## 11. Implementation checklist

These are work stages for one final deliverable, not product versions. Mark complete only after real validation.

- [ ] Initialize Git repository with SPEC.md, AGENTS.md and ignore rules; verify dependencies, Windows license and host resource budget.
- [ ] Create three VMs, install OSs, configure NAT/Host-only and verify initial access.
- [ ] Learn Ansible inventory, modules, tasks, variables and handlers; write and run a first Linux playbook manually; verify Linux ping and Windows win_ping.
- [ ] Explore WireGuard manually; automate VM peers, verify tunnel and restrict administrative access safely.
- [ ] Install native Wazuh, secure dashboard and automate guarded deployment; enroll both agents (alternate operation if necessary).
- [ ] Collect baseline SCA and vulnerability inventory before hardening.
- [ ] Explore SSH/PAM/Fail2Ban and Windows controls manually; automate and validate them.
- [ ] Implement IPv4/IPv6 GeoIP and custom Wazuh detection; test safe exceptions, persistence and alert generation.
- [ ] Configure logs and FIM on both endpoints; collect post-hardening SCA and analyze CVEs.
- [ ] Perform INV-001 through INV-007 and ASSESS-001 through ASSESS-003; collect genuine evidence and restore secure final state.
- [ ] Reproduce configuration from a clean VM snapshot/installation, check idempotence and run validation playbook; document deviations.
- [ ] Configure and pass CI, finish English documentation, review secrets/history and verify acceptance criteria before publication.

## 12. Acceptance criteria

All criteria start pending. For each, record pass/fail/blocked and evidence path in the corresponding report or checklist. Static lint alone cannot satisfy a runtime criterion.

| ID | Acceptance condition |
|---|---|
| AC-01 | Native all-in-one Wazuh services and dashboard operational in dedicated VM. |
| AC-02 | Linux agent enrolled and actual events verified. |
| AC-03 | Windows agent enrolled and actual events verified. |
| AC-04 | WireGuard management works and direct unauthorized management is denied; recovery access remains. |
| AC-05 | Post-bootstrap configuration reproducible from clean state using Ansible and documented checkpoints. |
| AC-06 | Effective Linux and Windows hardening verified. Confirm WinRM NTLM message encryption and interactive PowerShell over SSH from the Host PC's WireGuard IP. Verify that Windows SSH is denied over Host-only and other unauthorized paths, and remove temporary test access. |
| AC-07 | Fail2Ban ban, evidence and recovery verified. |
| AC-08 | IPv4/IPv6 GeoIP allow/deny tests, persistence, VPN exception, logtest and real custom alerts verified. |
| AC-09 | Actual Linux/Windows authentication events collected and attributable. |
| AC-10 | FIM creation/modification/deletion verified on both endpoints. |
| AC-11 | Baseline/post-hardening SCA and deviations documented honestly. |
| AC-12 | Actual CVEs analyzed, at least three if available; shortfall explained. |
| AC-13 | Seven investigations completed with evidence; missing detections reported and resolved or explicitly blocked. |
| AC-14 | Triage severity, mitigation and simulated escalation decisions justified. |
| AC-15 | Repeated Ansible runs demonstrate idempotence with explained exceptions. |
| AC-16 | GitHub Actions lint and syntax validation passes. |
| AC-17 | English README and technical documentation complete. |
| AC-18 | Real sanitized evidence linked to requirements/investigations. |
| AC-19 | Repository and history checked for secrets and unauthorized data. |
| AC-20 | Both endpoints simultaneously active and distinguishable in Wazuh; blocked if hardware prevents safe concurrency. |

The project is complete only when all mandatory criteria pass. Any change to an acceptance criterion requires explicit owner approval and a corresponding SPEC update. Do not present pending/blocked functionality as completed. The repository demonstrates practical skills, not formal certification.
