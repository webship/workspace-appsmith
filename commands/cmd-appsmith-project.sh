#!/usr/bin/env bash

# workspace-name: Appsmith (the Community Edition, with its test app)

# Installed by the Appsmith plugin (plugins.sh --install appsmith); __WORKSPACE__ is the workspace it was installed into.
#
# Build a site of the low-code app builder Appsmith in a container: its Community Edition from the official image, at
# the current release, as a service of the project at https://<name>.ddev.site, capped at 3 GB. With --install the site
# gets its first account (the instance's administrator); with --add-users also the other default accounts (developer,
# viewer), the workspace Webship with each account in its role, and the test app Webship Orders, deployed.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="appsmith";
distribution_title="Appsmith";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build an ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/appsmith/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/appsmith/args/arg-appsmith.sh || exit 1 ;

shift $#;

appsmith_build ;
