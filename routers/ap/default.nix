# Gemtek / Brightspeed XR1710G, OpenWrt U-Boot chainloader layout
{
  name,
  pkgs,
  lib,
  ...
}:

{
  # ImmortalWrt has not published an ImageBuilder with this device yet
  distribution = "openwrt";
  release = "snapshot";
  target = "airoha";
  variant = "an7581";
  # Wi-Fi, NPU and PHY firmware come with the device profile
  profile = "gemtek_xr1710g-ubi";
  features.baremetal = true;
  packages =
    bundles:
    with bundles;
    common
    ++ collectd
    # OpenWrt has no tcping
    ++ lib.remove "tcping" tools
    ++ [
      "luci"
      "luci-ssl"
    ];

  files = pkgs.runCommand "image-files" { } ''
    mkdir -p $out/etc/uci-defaults
    cat > $out/etc/uci-defaults/99-custom <<EOF
    uci -q batch << EOI
    set system.hostname='${name}'
    set network.lan.ipaddr=192.168.50.1
    commit
    EOI
    EOF
  '';
}
