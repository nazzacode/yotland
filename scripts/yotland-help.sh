# yotland-help [online|report|claude|try|update|let-in|shut-out] · no word: a menu
repo=https://github.com/nazzacode/yotland
here=$HOME/yotland              # your own copy of Yotland, for you and Claude to change
mark="# let in by yotland-help"

say() { printf "%s\n" "$@"; }
online() { curl -sfo /dev/null --max-time 8 https://cache.nixos.org/nix-cache-info; }
need_net() { online || { say "This needs the internet, and there is none. Choose 1 first."; return 1; }; }

get_online() {
  if online; then say "You are online."; return; fi
  nmcli radio wifi on || true
  if nmcli -t -f TYPE device | grep -qx wifi; then
    nmtui-connect || true
    if online; then say "You are online."; return; fi
  else
    say "Yotland finds no Wi-Fi here. The network parts it sees:"
    lspci -nnk | grep -iA3 -E 'network|ethernet|wireless' || say "  none"
    rfkill 2>/dev/null || true
  fi
  say "" "The quickest way online is a phone on a USB cable:"
  say "  Android   Settings, Hotspot and tethering, USB tethering"
  say "  iPhone    Settings, Personal Hotspot on; tap Trust when it asks"
  say "It connects by itself, also when the Wi-Fi does not work. Waiting for one minute …"
  for _ in $(seq 12); do if online; then say "You are online."; return; fi; sleep 5; done
  say "Still nothing. Choose 2 for a report of what is wrong."
}

report() {
  local f=$HOME/yotland-report.txt
  part() { say "" "── $1 ──"; shift; "$@" 2>&1 || true; }
  {
    date
    part system uname -a
    part version nixos-version --json
    part computer cat /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name /sys/class/dmi/id/product_version
    part "parts and drivers" lspci -nnk
    part usb lsusb
    part radios rfkill
    part network nmcli device
    part addresses ip -br address
    part screens hyprctl monitors
    part "desktop config" yot-config status
    part disks lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
    part "failed services" systemctl --failed --no-pager
    part "network messages" sudo journalctl -b --no-pager -n 150 -u NetworkManager -u wpa_supplicant
    part "kernel messages" sudo journalctl -k -b --no-pager -p warning -n 200
    part "desktop messages" journalctl --user -b --no-pager -p warning -n 150
  } > "$f"
  say "Written: $f. It names your networks and disks, and holds no passwords."
}

copy() {
  [ -d "$here/.git" ] && return
  need_net && say "Fetching your own copy of Yotland into $here …" && git clone -q "$repo" "$here"
}

ask_claude() {
  need_net || return 0
  copy; report
  say "Claude starts in $here. The first time, it asks you to sign in with your own account."
  cd "$here" && claude
}

try_copy() {
  copy
  say "Building this computer from $here. To go back: sudo nixos-rebuild switch --rollback"
  sudo nixos-rebuild switch --flake /etc/nixos --override-input yotland "path:$here"
}

update() {
  need_net || return 1
  say "This takes 5 to 30 minutes. You can go on working; your password is asked once."
  # one password for all of it. A version that does not build leaves the old one named in flake.lock.
  # `boot`: some updates cannot be put under a running desktop and are refused; they come with the restart
  if sudo bash -c 'cd /etc/nixos && cp -f flake.lock flake.lock.before || exit 1
    nix --extra-experimental-features "nix-command flakes" flake update yotland --flake /etc/nixos &&
      { nixos-rebuild switch --flake /etc/nixos || nixos-rebuild boot --flake /etc/nixos; } && exit 0
    cp -f flake.lock.before flake.lock; exit 1'
  then
    systemctl --user start --no-block nix-sync 2>/dev/null || true # the menu says what is left to do
    say "" "Done. Log out and in, or restart, to finish. To go back: the entry before in the start menu."
  else say "" "It did not work. You keep the version you have; the messages above say why."; return 1; fi
}

let_in() {
  local who keys a
  need_net || return 0
  say "This lets a friend, and the AI they use, work on this computer as you, over the internet, until you choose 7."
  read -rp "Your friend's GitHub name (empty: stop): " who
  [[ $who =~ ^[A-Za-z0-9-]+$ ]] || { say "Stopped."; return 0; }
  keys=$(curl -sf --max-time 15 "https://github.com/$who.keys" | grep -E '^(ssh|ecdsa|sk-)' || true)
  [ -n "$keys" ] || { say "GitHub has no key for $who."; return 0; }
  say "$(wc -l <<< "$keys") key(s) of github.com/$who."
  read -rp "Let $who in? (yes/no) " a; [ "$a" = yes ] || { say "Stopped."; return 0; }
  say "Sign in to Tailscale with your own account (it is free):"
  sudo tailscale up --qr
  mkdir -p ~/.ssh; chmod 700 ~/.ssh; touch ~/.ssh/authorized_keys; chmod 600 ~/.ssh/authorized_keys
  sed -i "/$mark/d" ~/.ssh/authorized_keys
  while read -r a; do say "$a $mark"; done <<< "$keys" >> ~/.ssh/authorized_keys
  say "" "Two things left:"
  say "  1  login.tailscale.com/admin/machines: the dots next to this computer, Share, and send $who the link"
  say "  2  tell $who:   ssh $USER@$(tailscale ip -4 | head -1)"
}

shut_out() {
  [ ! -e ~/.ssh/authorized_keys ] || sed -i "/$mark/d" ~/.ssh/authorized_keys
  sudo tailscale down || true
  say "Nobody gets in any more. A window that is open now closes when you restart."
}

run() {
  case $1 in
    1 | online) get_online ;; 2 | report) report ;; 3 | claude) ask_claude ;; 4 | try) try_copy ;;
    5 | update) update ;; 6 | let-in) let_in ;; 7 | shut-out) shut_out ;;
    *) say "yotland-help [online|report|claude|try|update|let-in|shut-out]"; return 2 ;;
  esac
}

if [ $# -gt 0 ]; then run "$1"; exit; fi
while :; do
  say "" "── Help and repair ──" \
    "  1  Get online" "  2  Write a report about this computer" "  3  Ask Claude (needs internet)" \
    "  4  Try the changes made in ~/yotland" "  5  Update Yotland" \
    "  6  Let a friend work on this computer" "  7  Stop letting them in"
  read -rp "A number, or Enter to leave: " n || exit 0
  [ -n "$n" ] || exit 0
  run "$n" || true
done
