{
  inputs = {
    immortalwrt-imagebuilder.url = "github:codgician/nix-immortalwrt-imagebuilder";
    nixpkgs.follows = "immortalwrt-imagebuilder/nixpkgs";
    openwrt-imagebuilder = {
      url = "github:astro/nix-openwrt-imagebuilder";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  nixConfig = {
    extra-substituters = [ "https://cache.codgician.me/immortalwrt" ];
    extra-trusted-public-keys = [ "immortalwrt:t17gIHmdp6G9DpukeaW0LCB32Lg+mPRvN0SNdGW1r90=" ];
  };

  outputs =
    {
      self,
      nixpkgs,
      immortalwrt-imagebuilder,
      openwrt-imagebuilder,
    }:
    let
      lib = nixpkgs.lib.extend (
        self: super: {
          fountaine-of-lucine = import ./lib.nix { lib = self; };
        }
      );
      foreachArch = func: lib.genAttrs [ "x86_64-linux" ] (system: func nixpkgs.legacyPackages.${system});
      inherit (lib.fountaine-of-lucine) getNixFileNamesWithoutExt getFolderNames;
      appNames = getNixFileNamesWithoutExt ./apps;
      mkApp = pkgs: name: {
        type = "app";
        program = import ./apps/${name}.nix { inherit self pkgs lib; };
      };
      bundleNames = getNixFileNamesWithoutExt ./bundles;
      bundles = lib.genAttrs bundleNames (name: import ./bundles/${name}.nix);
      routerNames = getFolderNames ./routers;
      mkImage =
        pkgs: name:
        import ./image.nix {
          inherit
            pkgs
            lib
            bundles
            name
            ;
          imagebuilders = {
            immortalwrt = immortalwrt-imagebuilder.lib;
            openwrt = openwrt-imagebuilder.lib;
          };
          router = import ./routers/${name} { inherit pkgs lib name; };
        };
    in
    {
      apps = foreachArch (pkgs: (lib.genAttrs appNames (mkApp pkgs)));

      formatter = foreachArch (
        pkgs:
        pkgs.writeShellApplication {
          name = "formatter";
          runtimeInputs = with pkgs; [
            treefmt
            nixfmt-rfc-style
          ];
          text = lib.getExe pkgs.treefmt;
        }
      );

      packages = foreachArch (pkgs: (lib.genAttrs routerNames (mkImage pkgs)));
    };
}
