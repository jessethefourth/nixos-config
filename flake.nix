# flakes:        https://wiki.nixos.org/wiki/Flakes
# home-manager:  https://nix-community.github.io/home-manager/index.xhtml#sec-flakes-nixos-module
# hardware:      https://github.com/NixOS/nixos-hardware
{
  description = "e4ght's NixOS + Home Manager";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware.url = "github:NixOS/nixos-hardware";
    # prebuilt nix-index db, powers comma (`, <cmd>`) + command-not-found
    # https://github.com/nix-community/nix-index-database
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # encrypted secrets in git, decrypted to /run/secrets at activation
    # https://github.com/Mic92/sops-nix
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, nixos-hardware, nix-index-database, sops-nix, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          ./hosts/nixos/configuration.nix
          nixos-hardware.nixosModules.lenovo-thinkpad-t495
          home-manager.nixosModules.home-manager
          nix-index-database.nixosModules.nix-index
          sops-nix.nixosModules.sops
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "hm-bak";
              users.e4ght = import ./home/home.nix;
            };
          }
        ];
      };

      formatter.${system} = pkgs.nixfmt;

      # dev shells, enter with `nix develop .#<name>`
      # https://nix.dev/manual/nix/stable/command-ref/new-cli/nix3-develop
      devShells.${system} = {
        # tauri v2 desktop apps (rust backend + web ui)
        # https://v2.tauri.app/start/prerequisites/
        # https://wiki.nixos.org/wiki/Tauri
        tauri = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            pkg-config gobject-introspection cargo rustc rustfmt clippy
            rust-analyzer cargo-tauri nodejs pnpm
          ];
          buildInputs = with pkgs; [
            at-spi2-atk atkmm cairo gdk-pixbuf glib gtk3 harfbuzz librsvg
            libsoup_3 pango webkitgtk_4_1 openssl
          ];
          shellHook = ''
            export XDG_DATA_DIRS="$GSETTINGS_SCHEMAS_PATH:$XDG_DATA_DIRS"
            export WEBKIT_DISABLE_DMABUF_RENDERER=1
          '';
        };

        # ai benchmarking. pip/uv wheels need libstdc++ and zlib to load
        # https://docs.astral.sh/uv/
        bench = pkgs.mkShell {
          packages = with pkgs; [ python3 uv hyperfine oha duckdb visidata ];
          LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath [
            pkgs.stdenv.cc.cc.lib pkgs.zlib
          ];
          shellHook = ''
            echo "bench shell: try  uv tool install inspect-ai  /  uv pip install lm-eval"
          '';
        };
      };
    };
}
