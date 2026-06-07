# Central setup task for nix-shared plugins
#
# Runs all plugin setup scripts sequentially to avoid race conditions
# when multiple plugins modify .claude/settings.json

{
  config,
  lib,
  ...
}:

let
  scripts = config.nix-shared.plugins.setupScripts;
  markers = config.nix-shared.plugins.markers;
in
{
  options.nix-shared.plugins = {
    setupScripts = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "List of plugin setup scripts to run sequentially";
    };

    markers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "List of marker file paths that indicate setup is complete";
    };
  };

  config = lib.mkIf (scripts != []) {
    tasks."nix-shared:setup" = {
      exec = lib.concatStringsSep "\n" scripts;
      before = [ "devenv:enterShell" ];
      # Skip if all marker files exist
      status = if markers == [] then null else ''
        for marker in ${lib.concatStringsSep " " (map (m: ''"${m}"'') markers)}; do
          [ -f "$marker" ] || exit 1
        done
        exit 0
      '';
    };
  };
}
