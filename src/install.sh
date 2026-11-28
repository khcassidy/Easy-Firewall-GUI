#!/bin/sh
# Install Easy Firewall. Run as root, e.g.:
#     su -c ./install.sh            (or: su -   then   ./install.sh)
#     ./install.sh <username>       to choose which user gets password-free on/off
# Without <username> the installer uses the user you switched to root from
# (works with su, su -, sudo and pkexec).
set -e
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "Please run as root, e.g.:  su -c $0"; exit 1; }
[ -x /usr/sbin/nft ] || { echo "nftables (/usr/sbin/nft) is required"; exit 1; }

# Which desktop user should be allowed to turn the firewall on/off etc.?
detect_user() {
  if [ -n "$1" ]; then echo "$1"; return; fi
  if [ -n "$SUDO_USER" ] && [ "$SUDO_USER" != root ]; then echo "$SUDO_USER"; return; fi
  if [ -n "$PKEXEC_UID" ]; then getent passwd "$PKEXEC_UID" | cut -d: -f1; return; fi
  # su / su -: the terminal we were started from still belongs to the real user
  t=$(tty 2>/dev/null) && o=$(stat -c %U "$t" 2>/dev/null) && \
    [ -n "$o" ] && [ "$o" != root ] && { echo "$o"; return; }
  u=$(logname 2>/dev/null) && [ -n "$u" ] && [ "$u" != root ] && echo "$u"
  return 0
}
DESKTOP_USER=$(detect_user "$1")
if [ -n "$DESKTOP_USER" ] && ! id "$DESKTOP_USER" >/dev/null 2>&1; then
  echo "No such user: $DESKTOP_USER"; exit 1
fi

install -m 0755 easyfw          /usr/local/sbin/easyfw
install -m 0755 easyfw-gui      /usr/local/bin/easyfw-gui
install -m 0755 easyfw-tray     /usr/local/bin/easyfw-tray
install -m 0644 org.easyfw.policy /usr/share/polkit-1/actions/org.easyfw.policy
install -m 0644 easyfw.desktop  /usr/share/applications/easyfw.desktop
install -m 0644 easyfw-tray.desktop /usr/share/applications/easyfw-tray.desktop
install -m 0644 easyfw-tray.desktop /etc/xdg/autostart/easyfw-tray.desktop

# Password-free on/off: polkit rule + "easyfw" group for the desktop user.
install -m 0644 49-easyfw.rules /etc/polkit-1/rules.d/49-easyfw.rules
getent group easyfw >/dev/null || groupadd -r easyfw
if [ -n "$DESKTOP_USER" ] && [ "$DESKTOP_USER" != root ]; then
  usermod -a -G easyfw "$DESKTOP_USER"
  echo "User '$DESKTOP_USER' can now turn the firewall on/off without a password."
else
  echo "NOTE: could not tell which user you are. To turn the firewall on/off"
  echo "      without a password, run as root:  usermod -a -G easyfw <your-username>"
  echo "      (or re-run:  ./install.sh <your-username>)"
fi

# Boot hook: rc.inet2 runs /etc/rc.d/rc.firewall if it is executable.
if [ -e /etc/rc.d/rc.firewall ] && ! cmp -s rc.firewall /etc/rc.d/rc.firewall; then
  bak=/etc/rc.d/rc.firewall.before-easyfw
  echo "Existing /etc/rc.d/rc.firewall saved as $bak"
  mv /etc/rc.d/rc.firewall "$bak"
  chmod -x "$bak"
fi
install -m 0755 rc.firewall /etc/rc.d/rc.firewall

# First install: start with the firewall OFF until you turn it on in the app.
install -d -m 0755 /etc/easyfw
if [ ! -e /etc/easyfw/config.json ]; then
  cat > /etc/easyfw/config.json <<'JSON'
{
  "version": 1,
  "enabled": false,
  "allow_ping": true,
  "trust_lan": false,
  "log_blocked": true,
  "rules": []
}
JSON
  chmod 0644 /etc/easyfw/config.json
fi

# (Re)start the stats monitor with the new code and load the current settings.
/usr/local/sbin/easyfw stop-monitor
/usr/local/sbin/easyfw apply

command -v update-desktop-database >/dev/null && update-desktop-database -q /usr/share/applications || true
echo
echo "Easy Firewall installed. Start it from the menu (System > Easy Firewall)"
echo "or run:  easyfw-gui"
echo
echo "The tray icon starts automatically at your next login."
echo "To start it now (as your normal user, not root):  easyfw-tray &"
