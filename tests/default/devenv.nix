{
  pkgs,
  lib,
  config,
  inputs,
  ...
}:
let
  stubs = import ../lib/stubs.nix { inherit pkgs; };
in
{
  imports = [
    ../claude-git/test.nix
  ];

  # Test bundled module import - all modules available via single import
  nix-shared.chrome-devtools.enable = true;
  nix-shared.claude-git.enable = true;
  nix-shared.chunkhound.enable = true;
  nix-shared.grepika.enable = true;

  packages = [ stubs.claude stubs.ollama stubs.pgrep ];
}
