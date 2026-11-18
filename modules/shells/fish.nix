{ config, ... }:

{

  xdg.configFile."fish/conf.d/00-hm-session-vars.fish".text = ''
    set -e __HM_SESS_VARS_SOURCED
  '';

  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      if test -f /usr/share/cachyos-fish-config/cachyos-config.fish
        source /usr/share/cachyos-fish-config/cachyos-config.fish
      end

      set -l hmSessionVars "${config.home.profileDirectory}/etc/profile.d/hm-session-vars.fish"
      if test -r "$hmSessionVars"
        source "$hmSessionVars"
      end
    '';
  };
}
