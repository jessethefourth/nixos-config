{
  description = "e4ght's NixOS + Home Manager";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          ./hosts/nixos/configuration.nix
          home-manager.nixosModules.home-manager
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

      devShells.${system} = {
        # `nix develop .#tauri` -> desktop app dev (Tauri v2: Rust backend + web UI)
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

        # `nix develop .#bench` -> AI benchmarking (pip/uv wheels need these libs)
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
