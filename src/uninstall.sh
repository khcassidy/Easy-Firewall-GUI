#!/bin/sh
# Remove Easy Firewall. Run as root, e.g.:  su -c ./uninstall.sh
[ "$(id -u)" = 0 ] || { echo "Please run as root, e.g.:  su -c $0"; exit 1; }
[ -x /usr/local/sbin/easyfw ] && /usr/local/sbin/easyfw unlock
[ -x /usr/local/sbin/easyfw ] && /usr/local/sbin/easyfw stop-monitor
[ -x /usr/local/sbin/easyfw ] && /usr/local/sbin/easyfw stop
pkill -f /usr/local/bin/easyfw-tray 2>/dev/null
rm -f /usr/local/sbin/easyfw /usr/local/bin/easyfw-gui \
      /usr/share/polkit-1/actions/org.easyfw.policy \
      /usr/share/applications/easyfw.desktop /run/easyfw.state /run/easyfw.stats \
      /usr/local/bin/easyfw-tray /usr/share/applications/easyfw-tray.desktop \
      /etc/xdg/autostart/easyfw-tray.desktop /etc/polkit-1/rules.d/49-easyfw.rules /etc/easyfw/lockdown
getent group easyfw >/dev/null && groupdel easyfw
if grep -q easyfw /etc/rc.d/rc.firewall 2>/dev/null; then
  rm -f /etc/rc.d/rc.firewall
  if [ -e /etc/rc.d/rc.firewall.before-easyfw ]; then
    mv /etc/rc.d/rc.firewall.before-easyfw /etc/rc.d/rc.firewall
    echo "Restored your previous /etc/rc.d/rc.firewall (not executable - chmod +x to re-enable)"
  fi
fi
echo "Easy Firewall removed. Settings kept in /etc/easyfw (delete it if you like)."
