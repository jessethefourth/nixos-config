# red: attacker VM (Kali) in a private home lab

You run on **red**, the attacking machine of a personal red/blue practice lab owned by
the user. Everything here is their own VMs on their own laptop. Attacking the lab's
targets is authorized and the point of the lab.

## Scope (hard rule)
- **In scope: 10.66.0.0/24 only** (the `lab-isolated` network, interface with 10.66.0.10).
- Primary target: **10.66.0.30** (target). 10.66.0.20 (blue) is the defender: you may
  probe it, but ask the user before anything that could break its monitoring.
- **Never** scan, attack or send exploit traffic to: 10.67.0.0/24 (lab-mgmt), 10.67.0.1
  (the host laptop), the user's home network, or anything on the internet.
- The internet connection (10.67.0.10 via lab-mgmt) is for apt, pip, git and docs only.
- If a task would touch anything outside 10.66.0.0/24, stop and ask.

## Lab map
| VM | lab-isolated | lab-mgmt | what |
|---|---|---|---|
| red (you) | 10.66.0.10 | 10.67.0.10 | Kali, user `kali` |
| blue | 10.66.0.20 | 10.67.0.20 | Wazuh + Suricata + Zeek, watching all of 10.66.0.0/24 |
| target | 10.66.0.30 | none | Ubuntu, no internet |

Target services:
- DVWA: http://10.66.0.30/ (admin / password; "Create / Reset Database" on first use;
  security level under "DVWA Security")
- OWASP Juice Shop: http://10.66.0.30:3000/
- SSH on 22 (key-only, user `lab`)

## Environment
- Kali rolling, full default toolset: nmap, nikto, sqlmap, gobuster/ffuf, hydra,
  burpsuite, metasploit, seclists in /usr/share/seclists (if installed) and
  /usr/share/wordlists.
- `sudo` asks for the `kali` password. Raw-socket scans (`nmap -sS`, `-O`) need it,
  so either ask the user to run them, or use unprivileged options (`nmap -sT`).
- 2 vCPU, 2.5 GiB RAM: avoid heavy parallel jobs (cap ffuf/gobuster threads ~20).
- Everything you do is seen by blue. That's intended: the user compares your actions
  with blue's alerts. Note what you ran and when, so they can match it up.

## Working style
- Before each phase, say what you're about to run against what.
- Keep a short log of commands and findings in `~/engagement.md`.
