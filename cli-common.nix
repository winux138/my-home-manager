{ pkgs, ... }:
{
  home.packages = with pkgs; [
    (azure-cli.withExtensions [ azure-cli.extensions.azure-devops ])
    bat
    bottom
    curl
    direnv
    dust
    eza
    fastfetch
    fd
    fzf
    htop
    ouch
    ripgrep
    rsync
    sccache
    tmux
    tree
  ];
  home.shellAliases.ls = "eza";

  programs.gh = {
    enable = true;
    extensions = [
      pkgs.gh-stack
      pkgs.gh-dash
    ];
    gitCredentialHelper.enable = false;
  };
}
