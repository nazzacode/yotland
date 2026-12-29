# The part of yotland-install that can hurt: which disks it offers, what it refuses, what it erases. Real disks (of the virtual
# machine), the real script; only the copying of the system is a stand-in, because the test has no network.
{ pkgs }:
let
  stand-in = name: text: lib.hiPrio (pkgs.writeShellScriptBin name text); # before the real one
  inherit (pkgs) lib;
  machine = efi: {
    virtualisation = {
      memorySize = 2048;
      emptyDiskImages = [ 40000 40000 40000 2000 40000 40000 ]; # vdb … vdg
      useEFIBoot = efi;
      useBootLoader = efi;
    };
    boot.loader.systemd-boot.enable = efi;
    boot.supportedFilesystems = [ "ntfs" ];
    services.lvm.enable = true;
    environment.systemPackages = with pkgs; [
      (stand-in "curl" "exit 0")
      (stand-in "nixos-install" ''echo "$@" > /tmp/installed'')
      (stand-in "nixos-enter" "cat > /tmp/password")
      (pkgs.runCommand "generate-config" { } "mkdir -p $out/bin; ln -s ${pkgs.nixos-install-tools}/bin/nixos-generate-config $out/bin/")
      dosfstools e2fsprogs ntfs3g lvm2 gawk
    ];
    environment.etc."yotland-install.sh".source = ../scripts/yotland-install.sh;
    environment.variables = {
      YOTLAND_LAYOUTS = "${pkgs.xkeyboard_config}/share/X11/xkb/rules/base.lst";
      YOTLAND_ZONES = "${pkgs.tzdata}/share/zoneinfo";
      YOTLAND_LOCK = "${pkgs.writeText "lock" "{}"}";
    };
  };
in
pkgs.testers.runNixOSTest {
  name = "yotland-installer-disk";
  nodes.uefi = machine true;
  nodes.bios = machine false;
  testScript = ''
    # the script ends by turning the computer off: here that only says so
    script = "sed 's/^  systemctl poweroff$/  echo TURNED OFF/' /etc/yotland-install.sh > /tmp/i.sh; "

    def install(m, *answers):
        """answers, one a line → (exit code, what it said)"""
        m.succeed("printf '%s\\n' " + " ".join(f"'{a}'" for a in answers) + " > /tmp/answers")
        return m.execute(f"{script} set +u; . /etc/set-environment; bash /tmp/i.sh < /tmp/answers 2>&1")

    def sums(m):
        """every disk that is not the system's own"""
        return m.succeed("for d in /dev/vd[b-g]; do dd if=$d bs=1M count=64 status=none | sha256sum; done")

    you = ["german", "de", "berlin", "Ada", "box", "one", "two", "secret", "secret"]

    for m in (uefi, bios):
        m.wait_for_unit("multi-user.target")
        # b, g empty · c Windows · d an old Linux on LVM, its volume open · e too small · f holds something odd
        m.succeed(
            "printf 'label: gpt\\nsize=20GiB, type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7\\n' | sfdisk -q /dev/vdc && udevadm settle && mkfs.ntfs -qQ -L Family /dev/vdc1",
            "printf 'label: gpt\\n,\\n' | sfdisk -q /dev/vdd && udevadm settle && pvcreate -q /dev/vdd1 && vgcreate -q old /dev/vdd1 && lvcreate -q -L 1G -n home old && mkfs.ext4 -q /dev/old/home",
            "echo treasure | dd of=/dev/vdf bs=1 seek=100000 conv=notrunc status=none",
            "udevadm settle",
        )
        before = sums(m)

        with subtest(f"{m.name}: it says what is on each disk, and stopping changes nothing"):
            code, out = install(m, "q")
            print(out)
            assert code != 0 and "nothing was changed" in out
            for line in ("vda, ", "in use right now", "too small", "Windows files, called \"Family\"", "a Linux volume group", "does not recognise"):
                assert line in out, line
            assert out.count("·  empty") == 2 and out.count("NOT EMPTY") == 3, out
            assert sums(m) == before
        with subtest(f"{m.name}: a disk with something on it needs its name typed, and no other"):
            for wrong in ("yes", "erase vdb", "vdc", ""):
                code, out = install(m, "2", wrong, *you, "vdc")
                assert code != 0 and "nothing was changed" in out, out
            assert sums(m) == before
        with subtest(f"{m.name}: the last question takes only the name of the disk"):
            for wrong in ("yes", "vdc", ""):
                code, out = install(m, "1", *you, wrong)
                assert code != 0 and "nothing was changed" in out, out
            code, out = install(m, "2", "erase vdc", *you, "yes")
            assert code != 0
            assert sums(m) == before
        with subtest(f"{m.name}: answers that run out stop it"):
            code, out = install(m, "1", "german")
            assert code != 0
            assert sums(m) == before

        def installed(disk, n, *sure):
            others = [s for i, s in enumerate(sums(m).splitlines()) if "bcdefg"[i] != disk]
            code, out = install(m, n, *sure, *you, f"vd{disk}")
            print(out)
            assert code == 0 and "TURNED OFF" in out, m.succeed("cat /tmp/yotland-install.log")
            assert [s for i, s in enumerate(sums(m).splitlines()) if "bcdefg"[i] != disk] == others, "another disk changed"
            m.succeed(f"findmnt -no SOURCE /mnt | grep -x /dev/vd{disk}2", "grep -x 'ada:secret' /tmp/password")
            m.succeed("grep -q 'keyboard = \"de\"' /mnt/etc/nixos/configuration.nix", "grep -q 'Europe/Berlin' /mnt/etc/nixos/configuration.nix")
            m.succeed("grep -q -- '--flake /mnt/etc/nixos#box' /tmp/installed", "nix-instantiate --parse /mnt/etc/nixos/configuration.nix")
            if m is uefi:
                m.succeed(f"findmnt -no SOURCE,FSTYPE /mnt/boot | grep -E '^/dev/vd{disk}1 +vfat'", "grep -q systemd-boot /mnt/etc/nixos/configuration.nix")
            else:
                m.succeed(f"grep -q 'device = \"/dev/vd{disk}\"' /mnt/etc/nixos/configuration.nix", "grep -q 'fsType = \"ext4\"' /mnt/etc/nixos/hardware-configuration.nix")

        with subtest(f"{m.name}: an empty disk is divided and mounted, and the others stay as they are"):
            installed("b", "1")
        with subtest(f"{m.name}: an install that stopped can be carried on"):
            m.succeed("rm /tmp/installed /tmp/password")
            code, out = install(m, "yes", "secret", "secret")
            assert code == 0 and "stopped before the end" in out, out
            m.succeed("grep -q box /tmp/installed", "grep -x 'ada:secret' /tmp/password", "umount -R /mnt")
        with subtest(f"{m.name}: a full disk, once its name is typed; also one whose old volumes are open"):
            installed("c", "2", "erase vdc")
            m.succeed("umount -R /mnt")
            installed("d", "3", "erase vdd")
            m.succeed("umount -R /mnt")
  '';
}
