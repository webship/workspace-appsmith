#!/usr/bin/env bash

# Installed by the Appsmith plugin (plugins.sh --install appsmith); __WORKSPACE__ is the workspace it was installed into.
#
# appsmithctl and the run of one Appsmith site of this workspace, in its container: say what the site is, run a command
# of appsmithctl (backup, restore, export_db, ...), restart it, show its log, say what it holds, remove what a stopped
# test run left, add or cancel the default accounts. Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="appsmith";

ARGPARSE_DESCRIPTION="Run appsmithctl for an Appsmith site of __WORKSPACE__: status, an appsmithctl command, a restart, its log, what it holds, a tidy-up, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/appsmith/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/appsmith/args/arg-appsmith-cli.sh || exit 1 ;

shift $#;

appsmith_cli_tool ;
