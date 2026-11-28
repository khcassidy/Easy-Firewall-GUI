# Easy Firewall (easyfw)

A simple firewall with a GUI and a tray icon for Slackware (KDE Plasma),
built on **nftables**. It doesn't use iptables, but the two can run side by side.

* Blocks all **incoming** connections except the services you allow.
  Outgoing traffic is never blocked.
* Presets for common services (SSH, Samba, KDE Connect, CUPS, Syncthing, ...)
  or a custom port. A service can be allowed from anyone, only from the local
  network, or from specific addresses/networks (several, IPv4 and IPv6).
* **Tray icon** with the on/off state, a badge showing blocked attempts in the
  last hour, and a menu to turn the firewall on/off or open the blocked log.
* **Blocked log** you can filter (period, address/network, port, protocol,
  interface), sort, and group. "Allow this port" turns an entry into a rule.
* **Emergency lockdown** button (app and tray): blocks *all* traffic in and out
  at once, including connections that are already open.
* Turning the firewall on/off, engaging or lifting a lockdown and viewing the
  log need **no password** for members of the `easyfw` group. Changing rules
  asks for the root password.
* Starts at boot through `/etc/rc.d/rc.firewall` (run by `rc.inet2`).
  
<img width="722" height="679" alt="image" src="https://github.com/user-attachments/assets/070ffcc3-296c-4a34-b58c-5003bf001cb7" />

## Install

From a release tarball:

    tar xzf easyfw-1.0.0.tar.gz
    cd easyfw-1.0.0
    su -c ./install.sh           # or: su -c "./install.sh <username>"

(or become root with `su -` first and run `./install.sh`; `sudo` works too if
you've set it up). From the source tree: `su -c src/install.sh`.

The installer adds the user you switched to root from (or `<username>`) to the
`easyfw` group. The firewall starts **off** on a fresh install: open **Easy Firewall**
from the menu (or run `easyfw-gui`), choose what to allow, then click **Turn on**.
The tray icon starts at your next login; to start it now, run `easyfw-tray &`.

Re-running the installer upgrades in place and keeps your settings. A running
tray icon restarts itself with the new version.

Remove with `su -c ./uninstall.sh`. Settings in `/etc/easyfw` are kept.

## Command line (as root)

    /etc/rc.d/rc.firewall start|stop|restart|status
    easyfw enable|disable  # turn on/off and remember it
    easyfw lockdown        # EMERGENCY: block all traffic in and out
    easyfw unlock          # lift the lockdown
    easyfw show            # active nftables rules
    easyfw log 50          # last 50 blocked packets (JSON)
    easyfw stats           # blocked-attempt counts (any user)
    easyfw version

## What the firewall does

Allowed: loopback, replies to your own connections, essential ICMP/ICMPv6
(including IPv6 neighbour discovery), DHCPv6 replies, ping (optional), the
local network (optional "trust my local network"), and your services.

Dropped quietly, without being logged or counted: broadcast/multicast chatter
that you haven't allowed, and stray TCP packets that are not connection requests
(for example, late replies to connections made before the firewall started).

Everything else is counted as a blocked attempt and logged (rate-limited to
about 5 lines a second) with the prefix `easyfw-blocked:`.

Only the `inet easyfw` (and, in lockdown, `inet easyfw_lockdown`) nftables tables are touched, and only incoming traffic to
this machine is filtered (there's no forward chain), so VM/container networking
keeps working. If a VM can't get an address from the host's DHCP/DNS, allow
67/UDP and 53 from the local network.

## Emergency lockdown

**Lockdown** (red button in the app, or in the tray menu) blocks everything:

* all incoming and outgoing traffic, **including connections that are already
  open**, plus forwarded traffic (VMs, containers)
* only loopback keeps working, so programs on this machine can still talk to
  each other
* outgoing attempts are *rejected*, so programs fail at once instead of hanging
* it stays on **after a reboot** until you lift it (flag file `/etc/easyfw/lockdown`)
* it's independent of the normal firewall: it works even if the firewall is off,
  and lifting it leaves your normal rules as they were

Engaging and lifting it need no password (to make lifting ask for the root
password, remove the `easyfw unlock` line from `49-easyfw.rules`). It lives in its own
nftables table, `inet easyfw_lockdown`. Note that a long lockdown also blocks
DHCP lease renewals, so the machine may lose its IP address until you lift it.
`uninstall.sh` always lifts the lockdown.

## Blocked log

Read from `/var/log/messages` plus last week's rotated `messages.1`, up to 5,000
entries, so it normally covers one to two weeks. Older entries go when syslog
rotates (weekly on Slackware).

## Statistics

A small root monitor (`easyfw monitor`, started automatically) reads the
nftables counter `blocked` every 2 seconds and writes `/run/easyfw.stats`, which
any user can read:

    {"state": "on", "total": 1234, "last_10min": 7, "last_hour": 42,
     "last_24h": 1234, "per_minute": [...60...], "per_hour": [...24...], ...}

`per_minute` and `per_hour` run oldest to newest. Counts survive ruleset reloads
and reset at reboot. A client that retries a blocked connection counts once
per retry.

## Files

| Installed path | What |
|---|---|
| `/usr/local/sbin/easyfw` | root helper: validates, generates and loads rules; monitor |
| `/usr/local/bin/easyfw-gui` | the app (PyQt6) |
| `/usr/local/bin/easyfw-tray` | tray icon (autostart: `/etc/xdg/autostart/easyfw-tray.desktop`) |
| `/etc/rc.d/rc.firewall` | boot hook |
| `/etc/easyfw/config.json` | your settings (`.bak` = previous version) |
| `/etc/easyfw/easyfw.nft` | the generated nftables ruleset |
| `/usr/share/polkit-1/actions/org.easyfw.policy` | polkit action for the helper |
| `/etc/polkit-1/rules.d/49-easyfw.rules` | password-free on/off for group `easyfw` |
| `/etc/easyfw/lockdown` | exists while the emergency lockdown is engaged |
| `/run/easyfw.state`, `/run/easyfw.stats` | live state and statistics |

## Development

    src/        all sources (the helper, app, tray, installer, system files)
    dist/       built release tarballs
    build.sh    builds dist/easyfw-<version>.tar.gz (+ .sha256)

The version is set in `src/easyfw` (`VERSION = "..."`). Bump it, then run
`./build.sh`.

Requirements: nftables, Python 3, PyQt6, polkit (all stock on Slackware-current).
