#!/usr/bin/env bash

# workspace-name: Baserow (the open-source edition, with its test table)

# Installed by the Baserow plugin (plugins.sh --install baserow); __WORKSPACE__ is the workspace it was installed into.
#
# Build a site of the no-code database Baserow in containers: its open-source edition from the official all-in-one
# image, at the current release, as a service of the project at https://<name>.ddev.site (capped at 2 GB). With
# --install the site's first account is administrator (staff); with --add-users also the default accounts member (a
# member of the workspace Webship) and non_member (in no workspace), the workspace Webship and its database Webship
# with the table Orders (the fields Customer, Status and Total, five rows).

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="baserow";
distribution_title="Baserow";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/baserow/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/baserow/args/arg-baserow.sh || exit 1 ;

shift $#;

baserow_build ;
