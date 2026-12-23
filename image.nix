# A router's image, composed by the official ImageBuilder from upstream's packages.
#
# `router` (routers/<name>) holds ImageBuilder settings (target, variant, profile, files, ...) and
#   packages      function from the package bundles to a package list ("-pkg" drops a default one)
#   features      arguments for the bundles, e.g. { baremetal = true; qmi = true; }
#   distribution  optional; "immortalwrt" (default) or "openwrt"
#   release       optional; defaults to the newest point release of `series`
{
  pkgs,
  lib,
  bundles,
  imagebuilders,
  name,
  router,
}:

let
  imagebuilder = imagebuilders.${router.distribution or "immortalwrt"};

  series = "25.12";

  # Packages with security fixes, and the first fixed version. An image that contains an older
  # one does not build.
  minVersions = {
    uhttpd = "2026.11.05~93b05e0b-r1"; # GHSA-788h-w5m4-j5xv
    ddns-scripts = "2.8.7-r3"; # GHSA-69pg-g68q-w734, exploitable with bind-host installed
  };

  # Packages newer than the ones ImmortalWrt has published. apk installs the newest version it
  # finds, so an entry has no effect once upstream catches up and can then be removed.
  newerPackages = [
    # noarch, from OpenWrt's feed. Upstream rebuilds it in place, which changes the hash even when
    # only timestamps differ; the Attic cache keeps the pinned build available.
    (pkgs.fetchurl {
      url = "https://downloads.openwrt.org/releases/25.12.7/packages/x86_64/packages/ddns-scripts-2.8.7-r3.apk";
      hash = "sha256-l6knyKXC/POgPqqkmQ9dPQLgLTP/qv/Mzt3vxoMMAfk=";
    })
  ];

  release =
    router.release
      or (lib.last (lib.naturalSort (lib.filter (lib.hasPrefix "${series}.") imagebuilder.releases)));

  packages = router.packages (
    lib.mapAttrs (
      _: bundle:
      bundle (
        {
          inherit lib release;
          inherit (router) target variant;
        }
        // router.features
      )
    ) bundles
  );
in
imagebuilder.build (
  {
    inherit pkgs release packages;
    extraImageName = name;

    # chown fails in the Nix sandbox in a way fakeroot does not ignore, and apk then reports an
    # error for every package.
    FAKEROOTDONTTRYCHOWN = "1";

    postConfigure = ''
      for package in ${toString newerPackages}; do
        file=packages/$(stripHash "$package")
        [ -e "$file" ] || ln -s "$package" "$file"
      done
    ''
    + router.postConfigure or "";

    # The builder ignores packages apk fails to install, so check what the image really contains.
    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck

      manifest=$(echo $out/*.manifest)
      installed() { awk -v name="$1" '$1 == name { print $3 }' "$manifest"; }
      failed=

      for package in ${lib.escapeShellArgs (lib.filter (p: !lib.hasPrefix "-" p) packages)}; do
        if [ -z "$(installed "$package")" ]; then
          echo "requested package is not in the image: $package" >&2
          failed=1
        fi
      done

      while read -r package minimum; do
        version=$(installed "$package")
        if [ -n "$version" ] && [ "$(${lib.getExe pkgs.apk-tools} version --test "$version" "$minimum")" = "<" ]; then
          echo "$package $version is vulnerable, need at least $minimum" >&2
          failed=1
        fi
      done <<EOF
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList (p: v: "${p} ${v}") minVersions)}
      EOF

      [ -z "$failed" ]
      runHook postInstallCheck
    '';
  }
  // removeAttrs router [
    "distribution"
    "features"
    "packages"
    "postConfigure"
  ]
)
