# GL.iNet XE3000
{ name, pkgs, ... }:

let
  # LuCI's translation compiler, for the files added here
  po2lmo = pkgs.stdenv.mkDerivation {
    name = "po2lmo";
    src = pkgs.fetchFromGitHub {
      owner = "immortalwrt";
      repo = "luci";
      rev = "f3a8385c9ed93ded6a6ed61ee481a08d6864dc99";
      sparseCheckout = [ "modules/luci-base/src" ];
      hash = "sha256-2ZaJ89STd60yqqMtTxvvfaaMCgqxvJr5jCf8QHIx/+w=";
    };
    dontConfigure = true;
    buildPhase = "make -C modules/luci-base/src po2lmo";
    installPhase = "install -Dm755 modules/luci-base/src/po2lmo $out/bin/po2lmo";
  };
in
{
  target = "mediatek";
  variant = "filogic";
  profile = "glinet_gl-xe3000";
  features = {
    baremetal = true;
    qmi = true;
    mhi = true;
    # two cores; irqbalance only adds a periodic wakeup
    irqbalance = false;
  };
  packages =
    bundles:
    with bundles;
    apps
    ++ cellular
    ++ common
    ++ collectd
    ++ proxy
    ++ qos
    ++ tools
    ++ usb
    ++ [
      "-libustream-openssl"
      "luci-ssl"
      "kmod-mtd-rw"
      "mt7981-wo-firmware"
      "kmod-mt7915-firmware"

      # battery monitoring (battery/)
      "coreutils-stty"
    ];

  # sms_led.sh (luci-app-sms-tool-js LED notifier) polls every second; SMS itself does not need it
  disabledServices = [ "my_new_sms" ];

  files = pkgs.runCommand "image-files" { } ''
    mkdir -p $out/etc
    cp ${./rc.local} $out/etc/rc.local
    cp -r ${./sysctl.d}/. $out/etc/sysctl.d
    cp -r ${./hotplug.d}/. $out/etc/hotplug.d
    mkdir -p $out/usr/share
    cp -r ${./nftables.d}/. $out/usr/share/nftables.d

    # Battery: MCU poller, ubus object (rpcd plugin), enabled service, LuCI status card
    install -Dm755 ${./battery/battery-monitor} $out/usr/sbin/battery-monitor
    install -Dm755 ${./battery/rpcd} $out/usr/libexec/rpcd/battery
    install -Dm755 ${./battery/battery.init} $out/etc/init.d/battery
    mkdir -p $out/etc/rc.d
    ln -s ../init.d/battery $out/etc/rc.d/S99battery
    install -Dm644 ${./battery/15_battery.js} $out/www/luci-static/resources/view/status/include/15_battery.js
    install -Dm644 ${./battery/acl.json} $out/usr/share/rpcd/acl.d/luci-mod-status-index-battery.json
    mkdir -p $out/usr/lib/lua/luci/i18n
    ${po2lmo}/bin/po2lmo ${./battery/po/zh_Hans/battery.po} $out/usr/lib/lua/luci/i18n/battery.zh-cn.lmo

    mkdir -p $out/etc/uci-defaults
    cat > $out/etc/uci-defaults/99-custom <<EOF
    uci -q batch << EOI
    set system.hostname='${name}'
    set network.lan.ipaddr=192.168.5.1
    commit
    EOI
    EOF
  '';
}
