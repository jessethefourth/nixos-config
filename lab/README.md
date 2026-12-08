# Home cyber lab

Red/blue practice lab on this laptop: a Kali attacker (**red**), a Wazuh + Suricata + Zeek
monitoring box (**blue**) and a deliberately vulnerable web server (**target**). Attack
traffic stays on an isolated virtual network. Target has no internet access, and no VM can
reach the home network.

Hypervisor: libvirt/qemu-kvm, declared in `hosts/nixos/virtualisation.nix`. Everything
runs as `e4ght` through the `libvirtd` group, so no sudo is needed. Disk images are in
`/var/lib/libvirt/images`, not in git and not in `$HOME`.

## Network

```
                      internet
                         |
              host NAT (10.67.0.1)          home LAN 172.19.19.0/24 etc.
                         |                   ^
                         |                   x  dropped: lab-mgmt -> 10/8, 172.16/12,
                         |                      192.168/16, 169.254/16, 100.64/10
   lab-mgmt  virbr-mgmt 10.67.0.0/24  (DHCP by MAC, NAT out)
   ----------+--------------------+-----------------------------------
             |                    |
         .10 |                .20 | mgmt0                 (target: none)
        +----+-----+       +------+-------+          +-------------+
        |   red    |       |     blue     |          |   target    |
        |   Kali   |       | Wazuh mgr +  |          | DVWA :80    |
        |          |       | Suricata +   |          | Juice :3000 |
        |          |       | Zeek on lab0 |          | Wazuh agent |
        +----+-----+       +------+-------+          +------+------+
         .10 |                .20 | lab0 (sensor)       .30 |
   ----------+--------------------+-------------------------+-------
   lab-isolated  virbr-lab 10.66.0.0/24   no routing, no DHCP,
                 the host has no address here; the bridge floods every
                 frame to every port (ageing_time 0), so blue sees it all
```

## Machines

| VM | lab-isolated | lab-mgmt | vCPU / RAM | Log in |
|---|---|---|---|---|
| red | 10.66.0.10 | 10.67.0.10 | 2 / 2.5 GiB | desktop `kali`/`kali`; ssh key-only as `kali`; `sudo` asks for `kali` |
| blue | 10.66.0.20 | 10.67.0.20 | 4 / 7 GiB | ssh key-only as `lab` (passwordless sudo) |
| target | 10.66.0.30 | none | 1 / 1.5 GiB | ssh key-only as `lab`, through blue |

| What | Where |
|---|---|
| Wazuh dashboard | https://10.67.0.20 (self-signed cert), user `admin` |
| DVWA | http://10.66.0.30 from red, `admin` / `password`; on first visit click "Create / Reset Database" |
| OWASP Juice Shop | http://10.66.0.30:3000 from red |
| Passwords (Wazuh admin, console logins for blue/target) | `~/.local/share/lab/passwords` (mode 600) |
| Lab ssh key | `~/.ssh/lab_ed25519` (lab only; `id_ed25519` is never used) |
| Lab known_hosts | `~/.local/share/lab/known_hosts` |

## Daily use

`lab.sh` isn't on PATH. Run it as `~/nixos-config/lab/lab.sh`.

| Command | What it does |
|---|---|
| `lab.sh status` | VM states, addresses, snapshot, host RAM free and VM RAM in use |
| `lab.sh start` | all three (blue first, so target's agent finds its manager) |
| `lab.sh start red` | red + target (4 GiB): attack practice without monitoring |
| `lab.sh start blue` | blue + target (8.5 GiB): detection work, attack from target's side or replay |
| `lab.sh stop` | clean shutdown of every lab VM; any still running after 3 min are forced off |
| `lab.sh reset` | stop, then revert all three to the `clean` snapshot |
| `lab.sh snapshot` | retake `clean` from the current state (all VMs must be off) |
| `lab.sh console red` | graphical console (virt-viewer) |
| `lab.sh ssh blue` | ssh via `lab/ssh_config`; `lab.sh ssh target` jumps through blue |

Hyprland: **Super+Shift+V** opens virt-manager, **Super+Ctrl+L** shows `lab.sh status`.

After a cold start, blue's dashboard needs about 1½–2 minutes before it answers (HTTP 503
until then).

### RAM
With all three running, the host has about 2–2.5 GiB left. During a session, close
browsers and don't load Ollama models. If the host gets tight, use a pair mode.

## Inside the VMs

- Every VM has tmux with the host's keys (prefix **C-a**, vi mode, `|` / `-` splits,
  hjkl). The status bar is colour-coded by role (red / blue / grey). `t` attaches to the
  session `lab`.
- The prompt starts with `[red]`, `[blue]` or `[target]`.
- On blue: `alerts` (live Wazuh alerts), `eve` (live Suricata alerts), `zconn` (live Zeek
  connections).
- Claude Code is on red and blue (`claude`, already logged in, and the login is part of
  the `clean` snapshot). Each has `~/CLAUDE.md` describing its role, the lab map, where the
  data is, and the scope rule: **only 10.66.0.0/24 may be targeted.** The sources are in
  `lab/claude/`. On red, Claude can't run `sudo nmap -sS` by itself; it asks you or uses
  `-sT`.

## Detection coverage

| Sensor | Sees | Shows up in Wazuh as |
|---|---|---|
| Suricata (ET Open, updated daily) on blue `lab0` | all lab-isolated traffic | `rule.groups: suricata`, rule 86601, `data.alert.signature` |
| Zeek on blue `lab0` (JSON, community-id) | all lab-isolated traffic | `rule.groups: zeek`: conn 100201, dns/http/ssl/ssh 100202, weird 100203, notice 100204 (level 8) |
| Wazuh agent on target | auth, syslog, dpkg, CIS checks, **DVWA Apache logs** | `agent.name: target`; web attacks 31103 (SQLi), 31105 (XSS), etc. |

The Zeek conn rule fires for **every connection**, so a single port scan produces about
1,400 alerts. To hide that noise in the dashboard, add a negative filter on
`rule.id: 100201`. Custom rules are in `/var/ossec/etc/rules/zeek_rules.xml` on blue.

## First exercise: scan and find yourself

1. `lab.sh start`, then wait for the dashboard to load.
2. On red (`lab.sh ssh red`, or the desktop):
   ```
   sudo nmap -sS -sV 10.66.0.30
   ```
   Expect 22 (OpenSSH), 80 (Apache, DVWA) and 3000 (Juice Shop, shown as `ppp?`).
3. Optional, on blue in a second tmux pane: `alerts` and `eve` to watch it live.
4. In the dashboard (**Threat Hunting**, or **Discover** on `wazuh-alerts-*`, last 15 min):
   - `rule.groups: suricata`: `-sV` probes trip **ET SCAN Possible Nmap User-Agent
     Observed**, plus some `SURICATA HTTP ...` / `Applayer ...` protocol-anomaly alerts.
     The SYN scan alone trips no ET signature. That's a useful lesson about what
     signature IDS does and doesn't catch.
   - `rule.groups: zeek and data.conn_state: REJ`: one entry per closed port probed (about
     1,000), clearly from 10.66.0.10. That's the scan, seen as connections.
   - `rule.groups: zeek and rule.id: 100203`: Zeek "weird" events from the probes.
5. Next: in DVWA (security "low"), try SQL injection on *SQL Injection* (`1' OR '1'='1`) and
   a reflected XSS. On the target agent, look for **31103 SQL injection attempt** and
   **31105 XSS attempt**. Then try `sqlmap` and compare how much of it Wazuh notices.
6. `lab.sh reset` when done.

## Building and rebuilding

All provisioning is scripted and idempotent where it can be. To rebuild a VM:
`virsh -c qemu:///system destroy <vm>; virsh -c qemu:///system undefine <vm> --remove-all-storage --snapshots-metadata`,
then run its script, then `vms/finish.sh <vm>`, then `lab.sh stop && lab.sh snapshot`.

| File | Does |
|---|---|
| `networks/lab-*.xml`, `networks/create.sh` | define + start the two networks (autostart) |
| `lib.sh` | addresses, MACs, sizes, image paths, ssh helpers, `build_ubuntu_vm` |
| `vms/red.sh` | Kali QEMU image + `virt-customize` (static IP, sshd key-only, lab key) |
| `vms/blue.sh` + `cloud-init/blue.yaml` | Ubuntu 24.04 + Wazuh 4.14 all-in-one + Suricata + Zeek, about 25 min |
| `vms/target.sh` + `cloud-init/target.yaml` | Ubuntu 24.04 + docker apps + Wazuh agent; then removes its mgmt NIC (needs blue running) |
| `vms/finish.sh <vm>` | tmux, shell rc, `CLAUDE.md`, Claude Code |
| `mgmt-nic.sh attach\|detach\|status <vm>` | add/remove a VM's internet NIC (e.g. to update target temporarily) |
| `lab.sh`, `ssh_config` | daily control |

Base images (downloaded once, checksums and GPG signatures verified) live in
`/var/lib/libvirt/images/base/`: Kali 2026.3 QEMU, Ubuntu 24.04 cloud image. The signing
keys are in `~/.local/share/lab/gnupg`.

### Updating target
Target has no internet by design. To update it: `lab.sh stop`, `mgmt-nic.sh attach target`,
start it, update (apt / `docker compose pull` in `/opt/lab/vulnapps`), stop,
`mgmt-nic.sh detach target`, then `lab.sh snapshot`.

## Safety

- lab-isolated has no route anywhere, and the host has no IP on it.
- lab-mgmt NATs to the internet, but a libvirt network hook (in `virtualisation.nix`) loads
  an nftables table that drops forwarding to private ranges and drops IPv6. Check it with
  `sudo nft list table inet lab_mgmt_guard`.
- VMs never autostart (`onBoot = "ignore"`) and shut down cleanly with the host.
- Ubuntu VMs use the Ubuntu mirrors over HTTPS. (A plain-HTTP mirror once served
  mismatched .debs during the build; apt rejected them.)
- `lab/.gitignore` blocks images, ISOs, keys and password files.

## Still to do by hand

1. **Change the Wazuh admin password**. The current one is the installer's random
   password. On blue:
   ```
   sudo bash /usr/share/wazuh-indexer/plugins/opensearch-security/tools/wazuh-passwords-tool.sh -u admin -p 'New-Passw0rd!'
   ```
   (8–64 characters with an upper-case letter, a lower-case letter, a digit and a symbol.)
   Update `~/.local/share/lab/passwords`, then `lab.sh stop && lab.sh snapshot`.
   **Otherwise the next `reset` brings back the old password.**
2. Optional: `sudo apt install seclists` on red for bigger wordlists, then retake the
   snapshot.
