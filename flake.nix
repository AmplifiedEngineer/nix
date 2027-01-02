# SPDX-FileCopyrightText: 2026 Igor Santos
# SPDX-License-Identifier: Apache-2.0
#
# The playbook and aetop binaries from their GitHub releases, each checked
# against a fixed hash.
#
#   nix run github:amplifiedengineer/nix#playbook -- --version
#   nix profile install github:amplifiedengineer/nix#playbook
#   nix profile install github:amplifiedengineer/nix#aetop
#
# The release workflow of amplifiedengineer/playbook rewrites the releases
# block below after each release (scripts/render-flake.sh in that repository)
# and opens a pull request here for it. Nothing else in this file is touched
# by it. The aetop version and hashes are in aetop.json, which
# .github/workflows/release.yml writes.
{
  description = "playbook and aetop: tools for Claude Code and Codex";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = { self, nixpkgs }:
    let
      # The version and the SRI hash of the release binary of each system.
      releases = {
        version = "0.46.1";
        x86_64-linux = "sha256-payishMkrfrJCYKZIfO38UVdioaMro4pecCB4ablqMM=";
        aarch64-linux = "sha256-b0SHsdy5Ty5V0i74+rOqZER6MhzpS82r7lH8e7KKH7s=";
        aarch64-darwin = "sha256-vYe26ZC1QAkPdYDntJm/0Rlb9zXdpjF9PhsHuVniIKQ=";
        # Placeholder until the first playbook release with an Intel Mac binary. The release
        # workflow rewrites it. Version 0.46.1 has no such binary.
        x86_64-darwin = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
      };

      aetopRelease = nixpkgs.lib.importJSON ./aetop.json;

      # The release target of each Nix system. Linux is static musl.
      targets = {
        x86_64-linux = "x86_64-unknown-linux-musl";
        aarch64-linux = "aarch64-unknown-linux-musl";
        aarch64-darwin = "aarch64-apple-darwin";
        x86_64-darwin = "x86_64-apple-darwin";
      };

      systems = builtins.attrNames targets;
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});

      package = name: system: pkgs:
        pkgs.stdenvNoCC.mkDerivation {
          pname = name;
          inherit (releases) version;

          src = pkgs.fetchurl {
            url = "https://github.com/amplifiedengineer/playbook/releases/download/v${releases.version}/playbook-${releases.version}-${targets.${system}}";
            hash = releases.${system};
          };

          # A prebuilt binary: nothing to unpack or build. Stripping or
          # patching would change the Linux binary (static musl, nothing to
          # patch) and could void the ad-hoc signature of the macOS one.
          dontUnpack = true;
          dontBuild = true;
          dontStrip = true;
          dontFixup = true;

          installPhase = ''
            runHook preInstall
            install -Dm755 "$src" "$out/bin/${name}"
            runHook postInstall
          '';

          meta = {
            description = "An engineering playbook for Claude Code";
            homepage = "https://github.com/amplifiedengineer/playbook";
            license = nixpkgs.lib.licenses.asl20;
            mainProgram = name;
            platforms = systems;
            sourceProvenance = [ nixpkgs.lib.sourceTypes.binaryNativeCode ];
          };
        };

      # The archive holds the aetop binary alone.
      aetopPackage = system: pkgs:
        pkgs.stdenvNoCC.mkDerivation {
          pname = "aetop";
          inherit (aetopRelease) version;

          src = pkgs.fetchurl {
            url = "https://github.com/amplifiedengineer/aetop/releases/download/v${aetopRelease.version}/aetop-${aetopRelease.version}-${targets.${system}}.tar.gz";
            hash = aetopRelease.hashes.${system};
          };

          sourceRoot = ".";
          dontConfigure = true;
          dontBuild = true;
          dontStrip = true;
          dontFixup = true;

          installPhase = ''
            runHook preInstall
            install -Dm755 aetop "$out/bin/aetop"
            runHook postInstall
          '';

          meta = {
            description = "AE Agent Budget Dashboard for Claude Code and Codex";
            homepage = "https://github.com/amplifiedengineer/aetop";
            license = nixpkgs.lib.licenses.asl20;
            mainProgram = "aetop";
            platforms = systems;
            sourceProvenance = [ nixpkgs.lib.sourceTypes.binaryNativeCode ];
          };
        };
    in
    {
      packages = forAllSystems (system: pkgs: rec {
        playbook = package "playbook" system pkgs;
        aetop = aetopPackage system pkgs;
        default = playbook;
      });

      apps = forAllSystems (system: pkgs: rec {
        playbook = {
          type = "app";
          program = "${self.packages.${system}.playbook}/bin/playbook";
        };
        aetop = {
          type = "app";
          program = "${self.packages.${system}.aetop}/bin/aetop";
        };
        default = playbook;
      });
    };
}
