{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { nixpkgs, ... }:
    let
      forAll = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ];
    in {
      devShells = forAll (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          common = with pkgs; [ nix cacert git ];
        in {
          default = pkgs.mkShell {
            packages = common ++ (with pkgs; [
              ripgrep vim
            ]);
          };

          python = pkgs.mkShell {
            packages = common ++ (with pkgs; [
              python3 uv
            ]);
          };
        });
    };
}
