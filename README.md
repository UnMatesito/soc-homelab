# SOC Homelab

**Security Monitoring · Infrastructure Automation · Incident Investigation**

![Wazuh](https://img.shields.io/badge/SIEM%20%2F%20XDR-Wazuh-005571)
![Ansible](https://img.shields.io/badge/Automation-Ansible-EE0000)
![Ubuntu](https://img.shields.io/badge/Endpoint-Ubuntu-E95420)
![Windows](https://img.shields.io/badge/Endpoint-Windows-0078D4)
![WireGuard](https://img.shields.io/badge/VPN-WireGuard-88171A)

> **Project status:** Planned — implementation and runtime validation pending. The architecture, controls and investigations below describe the approved scope, not completed results.

## Overview

SOC Homelab is a personal, reproducible Security Operations Center (SOC) laboratory designed to demonstrate practical SOC Analyst L1 skills through centralized security monitoring, threat detection, alert triage, incident investigation and mitigation.

The lab combines a dedicated Wazuh SIEM/XDR deployment, Linux and Windows endpoints, Ansible automation and secure remote administration through WireGuard. Its primary deliverables are reproducible configurations, documented security investigations and genuine technical evidence.

The project is inspired by Practical Assignment 6 of Security and Network Privacy (SyPeR) at Universidad Nacional de La Plata (UNLP), rebuilt as an independent personal lab. It is a portfolio project, not professional employment or a formal certification.

## Architecture

```mermaid
flowchart TB
    H["CachyOS · Ansible controller / SOC workstation"]
    subgraph LAB["VirtualBox laboratory"]
        S["soc-wazuh<br/>Ubuntu Server 24.04 LTS<br/>Manager · Indexer · Dashboard"]
        L["soc-linux<br/>Ubuntu Server 24.04 LTS<br/>Wazuh agent"]
        W["soc-windows<br/>Windows 11<br/>Wazuh agent"]
        L -->|"Agent events / enrollment"| S
        W -->|"Agent events / enrollment"| S
    end
    H -->|"WireGuard · SSH / HTTPS"| S
    H -->|"WireGuard · SSH"| L
    H -->|"WireGuard · WinRM HTTPS"| W
```

| Virtual machine | Role | vCPU | RAM | Dynamic disk |
| --- | --- | ---: | ---: | ---: |
| `soc-wazuh` | Native Wazuh all-in-one | 4 | 8 GiB | 80 GB |
| `soc-linux` | Linux endpoint | 2 | 2 GiB | 25 GB |
| `soc-windows` | Windows endpoint | 2 | 4 GiB | 64 GB minimum |

VirtualBox NAT provides outbound connectivity for updates; the Host-only network carries agent traffic and serves as the WireGuard underlay. Administrative access is restricted to the VPN after bootstrap. No Wazuh components or agents are installed on the physical host, and no lab services are exposed directly to the public internet.

## Technology stack

| Area | Technologies |
| --- | --- |
| SIEM / XDR | Wazuh Manager, Indexer, Dashboard and agents |
| Infrastructure | VirtualBox, Ubuntu Server 24.04 LTS, Windows 11 |
| Automation | Ansible, YAML, Jinja2, Bash, PowerShell |
| Secure administration | WireGuard, OpenSSH, WinRM over HTTPS |
| Linux protection | PAM, Fail2Ban, iptables/ip6tables, IPv4/IPv6 GeoIP filtering |
| Windows protection | Microsoft Defender, Windows Firewall, local security and audit policies |
| Monitoring | Authentication logs, Windows Event Log, FIM, SCA, vulnerability detection |
| Detection and assessment | Native Wazuh rules, custom GeoIP detection, MITRE ATT&CK, CIS Benchmarks |
| Code validation | Git, GitHub Actions, Ansible Lint, YAML Lint |

## Security investigations

The following investigations are planned. Each report will document observed events, affected assets, detection details, analyst severity, evidence, mitigation and the decision to close, monitor or simulate escalation to a CSIRT.

| ID | Investigation | Focus | Status |
| --- | --- | --- | --- |
| INV-001 | Linux Authentication Monitoring | Successful and failed SSH authentication | Pending |
| INV-002 | SSH Brute Force & Mitigation | Event correlation, Fail2Ban ban and recovery | Pending |
| INV-003 | GeoIP Unauthorized Access | IPv4/IPv6 firewall filtering and custom Wazuh alerts | Pending |
| INV-004 | File Integrity Monitoring | File creation, modification and deletion on both endpoints | Pending |
| INV-005 | Windows Authentication Monitoring | Windows Security events 4624 and 4625 | Pending |
| INV-006 | Windows Defender Detection | Harmless EICAR test and detection investigation | Pending |
| INV-007 | Account Management Monitoring | Local account creation and group membership events | Pending |

### Security assessments

| ID | Assessment | Expected deliverable |
| --- | --- | --- |
| ASSESS-001 | Vulnerability assessment | Actual CVE findings, affected packages, fix availability and remediation priorities |
| ASSESS-002 | Security Configuration Assessment | Baseline and post-hardening SCA results, deviations and residual findings |
| ASSESS-003 | Multi-endpoint monitoring | Linux and Windows agent status and endpoint-attributed events |

## SOC investigation workflow

```mermaid
flowchart LR
    E[Security event] --> C[Collection and detection]
    C --> T[Alert triage]
    T --> I[Investigation]
    I --> R[Mitigation if appropriate]
    R --> D{Disposition}
    D --> A[Close]
    D --> M[Monitor]
    D --> S[Simulate escalation]
```

Investigations distinguish raw events from alerts, blocked attempts from confirmed compromise, and Wazuh rule levels from analyst-assigned severity. MITRE ATT&CK mappings are included only where justified by observed activity.

## Infrastructure automation

Ansible is intended to configure the laboratory after manual VM creation, OS installation and initial management bootstrap. OS-specific roles will cover networking, Wazuh deployment, endpoint enrollment, hardening and monitoring. Configuration changes will be validated for idempotence and safe recovery.

The development approach combines hands-on experimentation with specification-driven, AI-assisted implementation. The lab operator performs the security investigations and validates the resulting configurations; agents assist with code, documentation and review.

- [SPEC.md](SPEC.md) — approved technical scope, requirements and acceptance criteria.
- [AGENTS.md](AGENTS.md) — development workflow, safety constraints and agent instructions.

## Deployment

Deployment automation is not yet available. The following describes the intended entry point after implementation, not currently executable instructions.

Prerequisites include three manually created VMs, supported operating systems, initial SSH and WinRM HTTPS access, controller dependencies and a private inventory. Tested versions and exact setup instructions will be recorded in `docs/deployment.md`.

From `ansible/`, after completing the documented prerequisites and required checkpoints:

```bash
ansible-playbook -i inventory/hosts.yml site.yml
ansible-playbook -i inventory/hosts.yml playbooks/validate.yml
```

VPN transport changes, baseline SCA collection and risky authentication or firewall changes require staged execution and human review. Per-host runs may be necessary due to memory constraints.

GitHub Actions will perform YAML lint, Ansible lint and playbook syntax checks. CI will not deploy infrastructure or access the private lab; runtime validation is separate.

## Repository layout

The following is the intended layout. Directories and files will be added only when they contain meaningful content.

```text
soc-homelab/
├── README.md
├── SPEC.md
├── AGENTS.md
├── ansible/           # Inventories, playbooks and roles
├── detections/        # GeoIP-specific rules and decoders if needed
├── docs/              # Architecture, deployment and assessments
├── investigations/    # Evidence-backed SOC investigation reports
├── evidence/          # Sanitized screenshots, alerts and validation outputs
├── scripts/           # Bootstrap helpers if needed
└── .github/workflows/  # Static configuration validation
```

## Evidence and validation

Evidence will be published alongside the relevant requirements and investigations after real lab execution. Planned evidence includes:

- Wazuh dashboard screenshots and sanitized alerts with host, timestamp and rule details.
- Agent status, WireGuard handshakes and effective security configurations.
- Ansible execution summaries and second-run idempotence results.
- Fail2Ban mitigation records and IPv4/IPv6 GeoIP detection tests.
- FIM events, SCA comparisons, CVE assessments and investigation reports.
- Successful CI checks and separate runtime validation results.

No sample alerts, generated screenshots or expected command outputs will be presented as observed evidence. Investigation links and screenshots will be added here once validated.

## Skills targeted

- SIEM/XDR deployment and centralized endpoint monitoring
- Security event analysis, alert triage and incident investigation
- Threat detection, log analysis and custom detection rules
- Vulnerability and security configuration assessment
- Linux and Windows hardening, secure networking and administration
- Infrastructure automation, reproducible configuration and technical documentation

These are learning objectives until supported by completed investigations and validation evidence.

## Limitations and responsible use

The physical host has 16 GB RAM. Running all three VMs with the proposed allocations requires more memory than is available once host overhead is included. Endpoints may therefore be operated alternately; simultaneous monitoring remains an explicit acceptance criterion and must be reported as blocked if it cannot be safely verified.

All simulations are restricted to authorized, isolated lab assets. GeoIP tests use controlled synthetic sources rather than claiming real foreign-origin traffic. EICAR is used as a harmless antivirus test artifact; no real malware or external targets are involved. Credentials, private keys, sensitive inventory and third-party data must not be committed.

## License

MIT is the proposed license for original project code. Licensing will be finalized before public release; third-party software and materials remain subject to their respective licenses.
