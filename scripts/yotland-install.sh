# yotland-install [--dry] · install Yotland onto disks you have already mounted at /mnt.
# It does not partition or format anything. Mount first: https://nixos.org/manual/nixos/stable/#sec-installation-manual-partitioning
# Writes /mnt/etc/nixos/{flake,configuration,hardware-configuration}.nix, shows them, asks, then runs nixos-install.
root=${YOTLAND_TARGET:-/mnt}
repo=${YOTLAND_FLAKE:-github:nazzacode/yotland}
dry=${1:-}

die() { echo "yotland-install: $*" >&2; exit 1; }
ask() { local a; read -rp "$1 [$2]: " a; echo "${a:-$2}"; }

[ "$dry" = --dry ] || [ "$(id -u)" = 0 ] || die "run with sudo"
[ "$dry" = --dry ] || mountpoint -q "$root" || die "nothing is mounted at $root. Partition, format and mount your disks first."
[ ! -e "$root/etc/nixos/flake.nix" ] || die "$root/etc/nixos/flake.nix exists; not touching it"

user=$(ask "User name" you)
[[ $user =~ ^[a-z_][a-z0-9_-]*$ ]] || die "not a valid user name: $user"
host=$(ask "Machine name" yotland)
[[ $host =~ ^[a-zA-Z0-9-]+$ ]] || die "not a valid machine name: $host"
kb=$(ask "Keyboard layout" us)
[[ $kb =~ ^[a-z,]+$ ]] || die "not a valid layout: $kb"
profile=$(ask "Graphics: full (discrete GPU) or light (integrated)" light)
[[ $profile =~ ^(full|light)$ ]] || die "full or light, not: $profile"
if [ -d /sys/firmware/efi ]; then
  boot='boot.loader.systemd-boot.enable = true; boot.loader.efi.canTouchEfiVariables = true;'
else
  disk=$(ask "BIOS machine: disk for the boot loader" /dev/sda)
  [[ $disk =~ ^/dev/[a-zA-Z0-9/_-]+$ ]] || die "not a disk: $disk"
  boot="boot.loader.grub = { enable = true; device = \"$disk\"; };"
fi

mkdir -p "$root/etc/nixos"
if [ "$dry" = --dry ]; then echo '{ }' > "$root/etc/nixos/hardware-configuration.nix"
else nixos-generate-config --root "$root"; fi

cat > "$root/etc/nixos/flake.nix" <<EOF
{
  inputs.yotland.url = "$repo";
  outputs = { yotland, ... }: {
    nixosConfigurations.$host = yotland.inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [ yotland.nixosModules.default ./hardware-configuration.nix ./configuration.nix ];
    };
  };
}
EOF
cat > "$root/etc/nixos/configuration.nix" <<EOF
{ pkgs, ... }:
{
  yotland = {
    enable = true;
    user = "$user";
    host = { keyboard = "$kb"; profile = "$profile"; };
  };
  users.users.$user = { isNormalUser = true; extraGroups = [ "wheel" "networkmanager" ]; };

  $boot
  networking.hostName = "$host";
  console.keyMap = "us";
  programs.firefox.enable = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  system.stateVersion = "26.11";
}
EOF
echo; cat "$root/etc/nixos/configuration.nix"; echo
[ "$dry" = --dry ] && exit 0
[ "$(ask "Install this now? (yes/no)" no)" = yes ] || { echo "Nothing installed. Edit the files, then: nixos-install --flake $root/etc/nixos#$host"; exit 0; }
# lock first: a lock file written during the install changes the folder being installed from, and nix stops
nix --extra-experimental-features "nix-command flakes" flake lock "path:$root/etc/nixos"
nixos-install --no-root-passwd --flake "$root/etc/nixos#$host"
echo "Set a password for $user:"
nixos-enter --root "$root" -c "passwd $user"
echo "Done. Reboot."
