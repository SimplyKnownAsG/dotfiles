{
  description = "Home Manager configuration of G";

  inputs = {
    # Specify the source of Home Manager and Nixpkgs.
    unstable = {
      url = "github:nixos/nixpkgs/nixos-unstable";
    };
    nixpkgs = {
      url = "github:nixos/nixpkgs/nixos-26.05";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixgl = {
      url = "github:nix-community/nixGL";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, unstable, home-manager, nixgl, ... }@inputs:
    let
      # enableOllama = true;  # Set to false for work
      lib = nixpkgs.lib;
    in
    {
      homeManagerModules.default = import ./.;

      homeConfigurations =
        let
          genConfig = system:
            let
              isDarwin = lib.hasSuffix "darwin" system;
            in
            home-manager.lib.homeManagerConfiguration {
              pkgs = import nixpkgs {
                inherit system;
                config.allowUnfree = true;
              };
              extraSpecialArgs = {
                nixgl = if isDarwin then null else nixgl;
                unstable = unstable;
                username = "g";
                homeDirectory = "/home/g";
                atHome = true;
              };
              modules = [
                ./.
              ];
            };
        in {
          g = genConfig "x86_64-linux";
        };
    };
}
