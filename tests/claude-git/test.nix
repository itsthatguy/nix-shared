# claude-git module test
# Import this in tests/default/devenv.nix to include in integration tests
#
# Note: Plugin installation verification requires a real claude CLI.
# CI uses stubs, so we only verify the module enables without error.
# Full plugin testing must be done locally.
{ ... }:
{
  enterTest = ''
    echo "claude-git: module enabled (plugin install requires real claude CLI)"
  '';
}
