# yotland-install [--dry] · put Yotland on a computer, from the USB stick. Nothing is written before the last question.
#   nothing mounted at /mnt    you choose one whole disk; it is erased and divided for you
#   your own mounts at /mnt    they are used as they are, nothing is divided or formatted
# Writes /mnt/etc/nixos/{flake,configuration,hardware-configuration}.nix and runs nixos-install.
# --dry asks the same questions, writes the files and stops.
set -euo pipefail; shopt -s inherit_errexit
root=${YOTLAND_TARGET:-/mnt}
repo=${YOTLAND_FLAKE:-github:nazzacode/yotland}
lock=${YOTLAND_LOCK:-}          # a flake.lock for the version on this stick: no compiling, no surprise from a newer one
sources=${YOTLAND_SOURCES:-}    # what that version is described in, already on the stick
layouts=${YOTLAND_LAYOUTS:-/run/current-system/sw/share/X11/xkb/rules/base.lst}
zones=${YOTLAND_ZONES:-/etc/zoneinfo}
log=${YOTLAND_LOG:-/tmp/yotland-install.log}
least=32000000000               # bytes; the system takes about half of this
dry=${1:-}

say() { printf '%s\n' "$*" >&2; }
die() { say "" "yotland-install: $*"; exit 1; }
head_() { say ""; say "── $* ──"; }
ask() { local a; read -rp "$1${2:+ [$2]}: " a || die "stopped, nothing was changed"; echo "${a:-${2:-}}"; }

# choose <question> <default> < "code<TAB>name" lines: takes a code or a word from the name, and asks again until one is left
choose() {
  local a hits n list; list=$(cat <&3)
  while :; do
    a=$(ask "$1" "$2"); [ -n "$a" ] || continue
    hits=$(awk -F'\t' -v a="$a" 'tolower($1) == tolower(a)' <<< "$list")
    [ -n "$hits" ] || hits=$(awk -F'\t' -v a="$a" 'BEGIN { a = tolower(a); b = a; gsub(/ /, "_", b) } index(tolower($2), a) || index(tolower($1), b)' <<< "$list")
    n=$(grep -c . <<< "$hits" || true)
    case $n in
      0) say "  Nothing found for \"$a\". Try another word." ;;
      1) say "  $(tr '\t' ' ' <<< "$hits")"; cut -f1 <<< "$hits"; return ;;
      *) head -n 15 <<< "$hits" | awk -F'\t' '{ printf "  %-28s %s\n", $1, $2 }' >&2
         [ "$n" -le 15 ] || say "  … and $((n - 15)) more"
         say "  Type one from the left." ;;
    esac
  done
}
layout_list() { awk '/^! /{ on = $2 == "layout"; next } on && NF > 1 { c = $1; $1 = ""; sub(/^ +/, ""); print c "\t" $0 }' "$layouts"; }
zone_list() {
  printf 'UTC\tno time zone\n'
  awk -F'\t' '/^#/ { next } NR == FNR { land[$1] = $2; next } { print $3 "\t" land[$1] }' "$zones/iso3166.tab" "$zones/zone.tab"
}

# ── disks ──
size() { numfmt --to=si --round=nearest --format=%.0f --suffix=B "$1" | sed -E 's/([0-9.]+)([A-Z]+)/\1 \2/'; }
of() { lsblk -dnbo "$2" "$1" | sed 's/^ *//; s/ *$//'; }        # of /dev/sda MODEL
name_of() { local m; m=$(of "$1" MODEL); echo "${1#/dev/}, $(size "$(of "$1" SIZE)"), ${m:-no model name}"; }

# why a disk cannot be taken; nothing when it can
refused() {
  # the whole answer is read before it is judged: a grep that stops early can make a pipe look failed
  if [ -n "$(lsblk -nro LABEL "$1" | grep -x YOTLAND)" ]; then echo "the stick you started from"
  elif [ -n "$(lsblk -nro MOUNTPOINTS "$1" | tr -d '\n')" ]; then echo "in use right now"
  elif [ "$(of "$1" RO)" = 1 ]; then echo "read-only"
  elif [ "$(of "$1" SIZE)" -lt "$least" ]; then echo "too small, $(size $least) is the least"
  elif [ -n "$(lsblk -nro TYPE "$1" | grep -vxE 'disk|part|lvm')" ]; then echo "part of a RAID or an open encrypted volume"
  fi
}
disks() { lsblk -dnro PATH,TYPE | awk '$2 == "disk" && $1 !~ /zram|\/fd|nbd|\/ram/ { print $1 }'; }

# what is on a disk, in words, one line for each thing; nothing when it is empty
contents() {
  local kids; kids=$(lsblk -nrpo PATH,TYPE "$1" | awk '$2 != "disk" { print $1 }')
  if [ -n "$kids" ]; then
    local k fs what
    for k in $kids; do
      fs=$(of "$k" FSTYPE)
      case $fs in
        ntfs) what="Windows files" ;;       BitLocker) what="Windows files, locked" ;;
        apfs | hfsplus) what="Mac files" ;; ext* | btrfs | xfs | f2fs | bcachefs | zfs_member) what="Linux files" ;;
        crypto_LUKS) what="Linux files, encrypted" ;; LVM2_member) what="a Linux volume group" ;;
        vfat) what="a small start partition, or files" ;; exfat) what="files" ;; swap) what="Linux swap" ;;
        "") what="a partition of an unknown kind" ;; *) what="$fs" ;;
      esac
      echo "$(size "$(of "$k" SIZE)")  $what$(of "$k" LABEL | sed 's/..*/, called "&"/')"
    done
  elif [ -n "$(wipefs -n "$1")" ]; then of "$1" FSTYPE | grep . || echo "a partition table, with nothing in it"
  elif ! blank "$1"; then echo "something this installer does not recognise"
  fi
}
# the first and the last 4 MB hold only zeros
blank() {
  local mb=$(($(of "$1" SIZE) / 1048576))
  for at in 0 $((mb - 4)); do
    [ "$(dd if="$1" bs=1M skip=$at count=4 status=none | tr -d '\0' | head -c1 | wc -c)" = 0 ] || return 1
  done
}

choose_disk() {
  local d why have i=0 n a; local -a can=()
  say "Yotland takes one whole disk. It cannot share a disk with Windows or another system."
  say ""
  for d in $(disks); do
    why=$(refused "$d")
    if [ -n "$why" ]; then say "   -  $(name_of "$d")  ·  not possible: $why"; continue; fi
    can+=("$d"); i=$((i + 1)); have=$(contents "$d")
    say "   $i  $(name_of "$d")  ·  $([ -n "$have" ] && echo "NOT EMPTY" || echo empty)"
    [ -z "$have" ] || sed 's/^/          /' <<< "$have" >&2
  done
  say ""
  [ "$i" -gt 0 ] || die "no disk here can take Yotland. Nothing was changed."
  while :; do
    n=$(ask "Which disk? Its number, or q to stop")
    [ "$n" != q ] || die "stopped, nothing was changed"
    if [[ $n =~ ^[0-9]{1,3}$ ]] && [ "$n" -ge 1 ] && [ "$n" -le "$i" ]; then break; fi
  done
  d=${can[$((n - 1))]}; have=$(contents "$d")
  if [ -n "$have" ]; then
    say "" ; say "  STOP. This disk is not empty: $(name_of "$d")"; sed 's/^/    /' <<< "$have" >&2
    say "  All of it would be gone, and nothing can bring it back."
    a=$(ask "To give this disk up, type: erase ${d#/dev/}")
    [ "$a" = "erase ${d#/dev/}" ] || die "that was something else, so nothing was changed"
  fi
  echo "$d"
}

part() { [[ $1 =~ [0-9]$ ]] && echo "$1p$2" || echo "$1$2"; }   # nvme0n1p1, sda1
divide() {
  local d=$1 pv vg plan try
  for pv in $(lsblk -nrpo PATH,FSTYPE "$d" | awk '$2 == "LVM2_member" { print $1 }'); do # an old Linux keeps its volumes open
    vg=$(pvs --noheadings -o vg_name "$pv" | tr -d ' ')
    [ -z "$vg" ] || vgchange -qan "$vg"
  done
  lsblk -nrpo PATH "$d" | tac | while read -r p; do wipefs -qaf "$p"; done
  if [ "$efi" = 1 ]; then plan='label: gpt\nsize=1GiB, type=uefi, name=yotland-start\ntype=linux, name=yotland\n'
  else plan='label: gpt\nsize=1MiB, type=21686148-6449-6E6F-744E-656564454649, name=yotland-start\ntype=linux, name=yotland\n'; fi
  # the system may still be looking at the old partitions, and then it does not take the new ones: wait and write them again
  for try in 1 2 3 4 5 6; do
    udevadm settle
    printf '%b' "$plan" | sfdisk -q --wipe always --wipe-partitions always "$d" 2>> "$log" || true
    udevadm settle
    [ "$(lsblk -nrpo PARTLABEL "$d" | grep -cE '^yotland(-start)?$')" != 2 ] || break
    [ "$try" != 6 ] || { say "The disk is still in use and could not be divided. Restart from the stick and try again."; return 1; }
    sleep 2
  done
  mkfs.ext4 -qF -L yotland "$(part "$d" 2)"
  # named types: this soon after formatting, mount may not see yet what is there
  mkdir -p "$root"; mount -t ext4 "$(part "$d" 2)" "$root"
  if [ "$efi" = 1 ]; then
    mkfs.vfat -F 32 -n YOTSTART "$(part "$d" 1)" > /dev/null
    mkdir -p "$root/boot"; mount -t vfat -o umask=0077 "$(part "$d" 1)" "$root/boot"
  fi
  udevadm settle
}

# ── the rest of the questions ──
ask_name() {
  local a
  while :; do
    a=$(ask "Your user name, one word in small letters"); a=${a,,}
    if [[ ! $a =~ ^[a-z_][a-z0-9_-]{0,30}$ ]]; then say "  Letters, numbers, - and _ only, and a letter first."
    elif [ "$(id -u "$a" 2>/dev/null || echo 9999)" -lt 1000 ]; then say "  The system uses \"$a\" itself. Take another."
    else echo "$a"; return; fi
  done
}
ask_host() {
  local a
  while :; do
    a=$(ask "A name for the computer" yotland)
    if [[ $a =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$ ]]; then echo "$a"; return; fi
    say "  Letters, numbers and - only."
  done
}
ask_password() {
  local a b
  while :; do
    read -rsp "Password (you will not see it while you type): " a || die "stopped, nothing was changed"; say ""
    [ -n "$a" ] || continue
    read -rsp "Once more: " b || die "stopped, nothing was changed"; say ""
    [ "$a" != "$b" ] || { printf '%s' "$a"; return; }
    say "  Those two were not the same."
  done
}
# the running desktop gets the layout too, so that the password is typed on the keys it will be typed on later
use_layout() {
  local run=/run/user/${SUDO_UID:-0}; [ -d "$run/hypr" ] || return 0
  sudo -u "#$SUDO_UID" env XDG_RUNTIME_DIR="$run" HYPRLAND_INSTANCE_SIGNATURE="$(ls -t "$run/hypr" | head -1)" \
    hyprctl eval "hl.config({ input = { kb_layout = \"$1\" } })" > /dev/null 2>&1 || say "  (this window keeps its old layout)"
}
# how much the graphics card can be asked to do: a card with 3 GB of its own memory gets everything
graphics() {
  local v; systemd-detect-virt -q 2>/dev/null && { echo software; return; }
  for v in /sys/class/drm/card*/device/mem_info_vram_total; do
    [ -e "$v" ] && [ "$(cat "$v")" -gt 3000000000 ] && { echo full; return; }
  done
  echo light
}
nvidia() { grep -qsx 0x10de /sys/class/drm/card*/device/vendor /sys/bus/pci/devices/*/vendor; }
online() { curl -sfo /dev/null --max-time 8 https://cache.nixos.org/nix-cache-info; }

write_config() { # user host layout zone profile
  mkdir -p "$root/etc/nixos"
  cat > "$root/etc/nixos/flake.nix" <<EOF
{
  inputs.yotland.url = "$repo";
  outputs = { yotland, ... }: {
    nixosConfigurations.$2 = yotland.inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [ yotland.nixosModules.default ./hardware-configuration.nix ./configuration.nix ];
    };
  };
}
EOF
  cat > "$root/etc/nixos/configuration.nix" <<EOF
# Your computer. After a change: sudo nixos-rebuild switch
{ pkgs, ... }:
{
  yotland = {
    enable = true;
    user = "$1";
    host = {
      keyboard = "$3";
      profile = "$5"; # full: a strong graphics card · light: built-in graphics · software: none
    };
    help.enable = true; # "Help and repair" in the launcher: internet, Claude, updates, a friend from afar
  };
  users.users.$1 = { isNormalUser = true; extraGroups = [ "wheel" "networkmanager" ]; };

  # More programs: search.nixos.org/packages. Instead of those that came with it: yotland.programs = with pkgs; [ firefox ghostty nautilus ];
  environment.systemPackages = with pkgs; [ ];

  networking.hostName = "$2";
  time.timeZone = "$4";
  $boot
  zramSwap.enable = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  system.stateVersion = "26.11"; # the version you started with; leave it
EOF
  if nvidia; then cat >> "$root/etc/nixos/configuration.nix" <<EOF

  # This computer has an NVIDIA card. It runs on the free driver now. For NVIDIA's own, take the # away and rebuild.
  # If the screen stays black after that, choose the version before in the start menu.
  # nixpkgs.config.allowUnfree = true;
  # services.xserver.videoDrivers = [ "nvidia" ];
  # hardware.nvidia.open = true; # false for cards older than the GTX 16 series
EOF
  fi
  echo "}" >> "$root/etc/nixos/configuration.nix"
}

failed() {
  say "" ; say "It stopped before the end. The messages above are also in $log"
  say "Try again:                  sudo yotland-install"
  say "Start over from the disk:   sudo umount -R $root; sudo yotland-install"
}
# a computer that prefers sticks would start the stick again: this once, it starts what was just installed
from_disk_next() {
  local id n; [ -d /sys/firmware/efi ] || return 0
  id=$(findmnt -no PARTUUID "$root/boot"); [ -n "$id" ] || return 0
  n=$(efibootmgr | grep -iF "$id" | sed -nE 's/^Boot([0-9A-F]{4})\*? Linux Boot Manager.*/\1/p' | head -n 1)
  [ -z "$n" ] || efibootmgr -qn "$n"
}
finish() { # user host password
  trap failed EXIT
  say "Copying the system. This takes 5 to 30 minutes. In the first few of them nothing moves; after that you see a counter."
  # take small scripts from the stick too, instead of making them again
  local how=(--option always-allow-substitutes true)
  # without internet nix stops looking anywhere at all, unless it is told that the stick is the only place
  online || how+=(--option substitute true --option substituters "'auto?trusted=1'")
  # shellcheck disable=SC2086  # a list of paths
  [ -z "$sources" ] || nix --extra-experimental-features nix-command copy --no-check-sigs --to "$root" $sources 2>> "$log"
  # `script` keeps the line that shows how far it is, and writes the log
  script -qeac "nixos-install --no-root-passwd --no-channel-copy ${how[*]} --flake '$root/etc/nixos#$2'" "$log" < /dev/null
  printf '%s:%s\n' "$1" "$3" | nixos-enter --root "$root" --silent -c chpasswd
  # the Wi-Fi you joined here is known there
  for f in /etc/NetworkManager/system-connections/*.nmconnection; do
    [ ! -e "$f" ] || install -D -m 600 -t "$root/etc/NetworkManager/system-connections" "$f"
  done
  sync
  trap - EXIT
  say "" ; say "Done. Yotland is on this computer."
  from_disk_next || true
  say "Press Enter and the computer turns off. Take the stick out, then turn the computer on again."
  read -rp "" || true
  systemctl poweroff
}

# ── start ──
[ "$dry" = --dry ] || [ "$(id -u)" = 0 ] || die "run it with sudo: sudo yotland-install"
if [ -e "$root/etc/nixos/flake.nix" ]; then
  # `|| true`: these files may be somebody else's
  user=$(sed -n 's/^ *user = "\(.*\)";$/\1/p' "$root/etc/nixos/configuration.nix" 2>/dev/null || true)
  host=$(sed -n 's/^ *networking.hostName = "\(.*\)";$/\1/p' "$root/etc/nixos/configuration.nix" 2>/dev/null || true)
  [ "$dry" != --dry ] && [ -n "$user" ] && [ -n "$host" ] && [ -e "$root/etc/nixos/flake.lock" ] || die "$root/etc/nixos/flake.nix exists already, so it is left alone"
  say "An install for $user that stopped before the end is at $root."
  [[ $(ask "Carry on with it? (yes/no)" yes) =~ ^[yY] ]] || die "stopped. To start over from the disk: sudo umount -R $root; sudo yotland-install"
  password=$(ask_password)
  finish "$user" "$host" "$password"
  exit 0
fi
efi=0; [ ! -d /sys/firmware/efi ] || efi=1
disk=""

say "This puts Yotland on this computer. Nothing is changed before the last question."
if [ "$dry" != --dry ] && ! online; then
  head_ "Internet"
  say "There is no internet connection. With a cable it comes by itself."
  if [ -n "$lock" ]; then say "The system is on the stick, so you can go on without one."; fi
  if [[ $(ask "Choose a Wi-Fi network now? (yes/no)" yes) =~ ^[yY] ]]; then nmtui-connect || true; fi
  online || [ -n "$lock" ] || die "still no internet. Nothing was changed."
fi

if [ "$dry" != --dry ]; then
  head_ "Disk"
  udevadm settle
  if mountpoint -q "$root"; then say "You have mounted your own partitions at $root. They are used as they are."
  else disk=$(choose_disk); fi
fi

head_ "Keyboard and place"
say "A language, a country or a code: german, uk, us"
kb=$(choose "Keyboard" us 3< <(layout_list))
[ "$dry" = --dry ] || use_layout "$kb"
say "A city or a country: london, germany"
zone=$(choose "Time zone" "" 3< <(zone_list))

head_ "You"
user=$(ask_name)
host=$(ask_host)
[ "$dry" = --dry ] || password=$(ask_password)

profile=$(graphics)
if [ "$efi" = 1 ]; then
  boot='boot.loader.systemd-boot = { enable = true; configurationLimit = 10; }; boot.loader.efi.canTouchEfiVariables = true;'
else
  grub=$disk
  [ -n "$grub" ] || [ "$dry" = --dry ] || grub=$(ask "Old-style (BIOS) computer: which disk does it start from" /dev/sda)
  boot="boot.loader.grub = { enable = true; device = \"${grub:-/dev/sda}\"; };"
fi

if [ "$dry" = --dry ]; then
  mkdir -p "$root/etc/nixos"; echo '{ }' > "$root/etc/nixos/hardware-configuration.nix"
  write_config "$user" "$host" "$kb" "$zone" "$profile"
  exit 0
fi

head_ "The last question"
say "  user        $user"
say "  computer    $host"
say "  keyboard    $kb"
say "  time zone   $zone"
say "  graphics    $profile$(nvidia && echo ", NVIDIA with the free driver" || true)"
if [ -n "$disk" ]; then
  was=$(contents "$disk"); id=$(of "$disk" MODEL,SERIAL,SIZE)
  say "  disk        $(name_of "$disk")"
  say ""
  if [ -n "$was" ]; then say "Everything on this disk is erased now."; else say "This disk is empty and will be used whole."; fi
  [ "$(ask "To begin, type the name of the disk, ${disk#/dev/}")" = "${disk#/dev/}" ] || die "that was something else, so nothing was changed"
  # the same disk, still free, still holding what you were shown
  [ -z "$(refused "$disk")" ] && [ "$(of "$disk" MODEL,SERIAL,SIZE)" = "$id" ] && [ "$(contents "$disk")" = "$was" ] || die "the disk changed in the meantime. Nothing was changed; start again."
else
  say "  disk        what you mounted at $root"
  say ""
  [ "$(ask "Install now? (yes/no)" no)" = yes ] || die "stopped, nothing was changed"
fi

trap failed EXIT
if [ -n "$disk" ]; then say "" ; say "Preparing the disk …"; divide "$disk"; fi
nixos-generate-config --root "$root" 2>> "$log"
write_config "$user" "$host" "$kb" "$zone" "$profile"
if [ -n "$lock" ]; then install -m 644 "$lock" "$root/etc/nixos/flake.lock"
else # lock first: a lock file written during the install changes the folder being installed from, and nix stops
  nix --extra-experimental-features "nix-command flakes" flake lock "path:$root/etc/nixos"
fi
finish "$user" "$host" "$password"
