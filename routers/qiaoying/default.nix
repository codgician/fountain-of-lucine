# BananaPi R3-Mini
{ name, pkgs, ... }:

{
  target = "mediatek";
  variant = "filogic";
  profile = "bananapi_bpi-r3-mini";
  features.baremetal = true;
  rootFsPartSize = 7384;
  packages =
    bundles:
    with bundles;
    apps
    ++ common
    ++ collectd
    ++ iptv
    ++ nas
    ++ proxy
    ++ qos
    ++ tools
    ++ usb
    ++ [
      "-libustream-openssl"
      "luci-ssl"
      "kmod-mtd-rw"
      "kmod-sound-soc-mt7986"
      "kmod-sound-soc-mt7986-wm8960"
      "kmod-mt7915-firmware"
      "mmc-utils"
    ];

  files = pkgs.runCommand "image-files" { } ''
    mkdir -p $out/etc
    cp -r ${./hotplug.d}/. $out/etc/hotplug.d
    cp -r ${./sysctl.d}/. $out/etc/sysctl.d
    cp ${./rc.local} $out/etc/rc.local
    cp -r ${./www}/. $out/www
    mkdir -p $out/usr/share
    cp -r ${./nftables.d}/. $out/usr/share/nftables.d

    mkdir -p $out/etc/uci-defaults
    cat > $out/etc/uci-defaults/99-custom <<EOF
    uci -q batch << EOI
    set system.hostname='${name}'
    set network.lan.ipaddr=192.168.6.1
    commit
    EOI
    EOF

    cp ${./uci-defaults}/* $out/etc/uci-defaults  
  '';
}
