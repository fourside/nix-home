{
  description = "fourside's personal home-manager config for WSL";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
      # 再配布が許されていないパッケージは既定で評価が拒まれる。
      # 許すのは名前を挙げたものだけにして、ほかの unfree が紛れ込んだら気づけるようにする。
      # このモジュールを取り込む側の flake も、自分の pkgs にこの一覧を許可させる必要がある。
      allowedUnfree = [ "obsidian" "antigravity-cli" ];
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) allowedUnfree;
      };
    in {
      lib = { inherit allowedUnfree; };

      homeManagerModules.default = ./home.nix;

      homeConfigurations.fourside = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [
          ./home.nix
          {
            home.username = "fourside";
            home.homeDirectory = "/home/fourside";
            nixHome.checkout = "/home/fourside/dev/nix-home";
            # 初回構築時の home-manager リリースに合わせる。以後は据え置き。
            home.stateVersion = "25.05";
          }
        ];
      };
    };
}
