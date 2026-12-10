#!/usr/bin/env bash

# workspace-name: Shopware (open-source e-commerce, Community Edition)

# Installed by the Shopware plugin (plugins.sh --install shopware); __WORKSPACE__ is the workspace it was installed into.
#
# Build a shop of the open-source e-commerce platform in containers, on DDEV at https://<name>.ddev.site: its
# production template at the release the plugin pins (the Community Edition, MIT), on nginx, PHP and MariaDB, in
# production mode, with a worker for its message queue. With --install the shop is installed and the workspace account
# is an administrator; with --add-users the default accounts (administrator, editor, the customer customer@example.com);
# with --demo-data the free demo catalogue. Its CLI is `bin/console`, through
# bash cmd-tools-shopware-console.sh <name> --run "<command>".

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="shopware";
distribution_title="Shopware";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} shop (the Community Edition) in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/shopware/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/shopware/args/arg-shopware.sh || exit 1 ;

shift $#;

shopware_build ;
