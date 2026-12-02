{ lib, pkgs, unstable, ... }:
let
in
{
  imports = [
    ./cli-common.nix
    ./helix.nix
    ./herdr.nix
    ./git.nix
    ./kitty.nix
    ./tmux.nix
    ./polybar.nix
  ];

  programs.home-manager.enable = true;

  fonts.fontconfig.enable = true;

  home = {
    packages = with pkgs; [
      keepassxc
      # quickshell
      polybar
      brightnessctl
      flameshot

      xclip
      arandr
      parallel

      # fonts
      font-awesome
      dina-font
      liberation_ttf
      mplus-outline-fonts.githubRelease
      nerd-fonts.iosevka
      nerd-fonts.symbols-only
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      # proggyfonts
    ];

    username = "ju";
    homeDirectory = "/home/ju";

    stateVersion = "25.11";
  };
}
