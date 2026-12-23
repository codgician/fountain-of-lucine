# ⛲️ Fountain Of Lucine

[![build](https://github.com/codgician/fountain-of-lucine/actions/workflows/build.yml/badge.svg)](https://github.com/codgician/fountain-of-lucine/actions/workflows/build.yml)
[![evergreen](https://github.com/codgician/fountain-of-lucine/actions/workflows/evergreen.yml/badge.svg)](https://github.com/codgician/fountain-of-lucine/actions/workflows/evergreen.yml)

Where all water gathers: the origin of all my ImmortalWrt device images.

Each router in `routers/` names a target, a device profile, packages and files. [`image.nix`](image.nix) composes its image with the official ImageBuilder, pinned by [nix-immortalwrt-imagebuilder](https://github.com/codgician/nix-immortalwrt-imagebuilder). Images follow the newest 25.12 point release and the package updates upstream publishes for it. `ap` uses OpenWrt's snapshot ImageBuilder, pinned by [nix-openwrt-imagebuilder](https://github.com/astro/nix-openwrt-imagebuilder), because ImmortalWrt does not publish one for the device yet.

A build fails if a requested package is missing from the image, or if a package is older than the minimum version listed in `image.nix`.

CI rebuilds the images when the pins change, caches downloads in the `immortalwrt` Attic cache, because upstream deletes replaced packages, and publishes the images to releases.
