#!/usr/bin/env bash

# Installed by the Baserow plugin (plugins.sh --install baserow); __WORKSPACE__ is the workspace it was installed into.
#
# The site's own CLI and the run of one Baserow site of this workspace, in its container: say what the site is, run a
# command of the site's management CLI (showmigrations, ...), restart it, show its log, say what it holds, remove what a
# stopped test run left, add or cancel the default accounts. Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="baserow";

ARGPARSE_DESCRIPTION="Run the site's own CLI for a Baserow site of __WORKSPACE__: status, a CLI command, a restart, its log, what it holds, a tidy-up, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/baserow/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/baserow/args/arg-baserow-cli.sh || exit 1 ;

shift $#;

baserow_cli_tool ;
