{ config, lib, pkgs, ... }:

let
  autostartPosix = ''
    if [[ $- == *i* ]] && [ -z "$TMUX" ] && [ -z "$NVIM" ] && [ -z "$NO_TMUX" ] \
       && [ "$TERM_PROGRAM" != "vscode" ] && command -v tmux >/dev/null 2>&1; then
      exec tmux new-session -A -s main
    fi
  '';

  autostartFish = ''
    if status is-interactive
      and not set -q TMUX
      and not set -q NVIM
      and not set -q NO_TMUX
      and test "$TERM_PROGRAM" != vscode
      and command -q tmux
      exec tmux new-session -A -s main
    end
  '';
in
{
  home.packages = [ pkgs.gawk ];

  programs.tmux = {
    enable = true;
    terminal = "tmux-256color";
    escapeTime = 10;

    plugins = with pkgs.tmuxPlugins; [
      yank
      tmux-window-name
      resurrect
      dracula
      vim-tmux-navigator
      continuum
    ];
  };

  # Plugin options must precede Home Manager's plugin initialization.
  xdg.configFile."tmux/tmux.conf".text = lib.mkOrder 900 ''
    ${builtins.readFile ../configs/tmux.conf}
    bind d run-shell '${pkgs.tmuxPlugins.resurrect}/share/tmux-plugins/resurrect/scripts/save.sh && tmux detach'
  '';

  programs.fish.interactiveShellInit =
    lib.mkIf config.programs.fish.enable (lib.mkAfter autostartFish);
  programs.zsh.initContent =
    lib.mkIf config.programs.zsh.enable (lib.mkAfter autostartPosix);
  programs.bash.initExtra =
    lib.mkIf config.programs.bash.enable autostartPosix;
}
