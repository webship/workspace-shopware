#!/usr/bin/env bash

# Installed by the Shopware plugin (plugins.sh --install shopware); __WORKSPACE__ is the workspace it was installed into.
#
# The CLI of a shop of this folder: `bin/console <command>` in its web container (--run), what the shop holds
# (--counts: products, categories, customers, orders, promotions, roles, accounts), or the tidy-up after a stopped test
# run (--tidy). With no option it says the platform's version.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

ARGPARSE_DESCRIPTION="Run the CLI of a shop in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/shopware/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/shopware/args/arg-shopware-console.sh || exit 1 ;

shift $#;

shopware_console_tool ;
