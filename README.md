# Purpose

This repository contains a safe, self-contained Linux red-team simulation script for testing Wazuh-based blue-team detection. It stages realistic persistence, privilege escalation, file modification, stealth, and logging events, then automatically reverts all changes before exiting. The script will clean itself up automatically.

## Test

```
curl -fsSL "https://raw.githubusercontent.com/rasmusjonsson404/incident-management-redteamtest/main/redteam_sim.sh" -o redteam_sim.sh && chmod +x redteam_sim.sh && sudo ./redteam_sim.sh
```

## MITRE ATT&CK / Wazuh Detection Mapping

| Script Action | MITRE ATT&CK Technique ID | Tactic | Expected Wazuh Detection Source |
|---|---:|---|---|
| Root check / suffix generation / helper setup | N/A — operational, not an adversary technique | N/A | N/A |
| Create local user account with `useradd -m -s /bin/bash` | T1136.001 — Create Account: Local Account | Persistence, Privilege Escalation, Defense Evasion | `auth.log`; also possible `syscheck` / `auditd/whodata` due to `/etc` account file changes |
| Add account to `sudo` group with `usermod -aG sudo` | T1548.003 — Abuse Elevation Control Mechanism: sudo and Sudo Caching | Privilege Escalation, Defense Evasion | `auth.log` |
| Create hidden directory inside `/etc` | T1564.003 — Hidden Files and Directories | Defense Evasion | `syscheck`; `auditd/whodata` |
| Create hidden file inside an existing `/home` directory | T1564.003 — Hidden Files and Directories | Defense Evasion | `syscheck`; `auditd/whodata` |
| Timestomp newly created hidden artifacts with `touch -r /etc/passwd` | T1070.006 — Indicator Removal: Timestomping | Defense Evasion | `auditd/whodata`; `syscheck` if timestamp/FIM state is monitored |
| Create short-lived masqueraded payload named `systemd-journald` | T1036.005 — Masquerading: Match Legitimate Name or Location | Defense Evasion | `syscheck`; `auditd/whodata` |
| Delete short-lived payload after 2 seconds | T1070.004 — Indicator Removal: File Deletion | Defense Evasion | `auditd/whodata`; `syscheck` if a persistent state scan catches the transient file |
| Append local hosts entry to `/etc/hosts` | T1565.001 — Modify Network Configuration: Hosts File | Defense Evasion | `syscheck`; `auditd/whodata` |
| Send correlation marker with `logger -t SYS_MAINT` | N/A — SOC correlation marker, not a direct ATT&CK technique | N/A | `syslog` |
| Cleanup: remove user/home, hidden files/directories, restore `/etc/hosts` | N/A — safe reversion / operator cleanup | N/A | `auth.log`; `syscheck`; `auditd/whodata` |
