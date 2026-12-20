#!/usr/bin/env bash

# workspace-name: Memos (the self-hosted notes app, with its accounts and made-up notes)

# Installed by the Memos plugin (plugins.sh --install memos); __WORKSPACE__ is the workspace it was installed into.
#
# Build a Memos app, the open-source, self-hosted notes app, in containers: the official release binary, checked
# against the release's checksums, served from a generic project at https://<name>.ddev.site with its data in a SQLite
# file of its own. With --install the site script of the step pack (the accounts, their notes, the counts, the
# tidy-up); with --add-users its default accounts administrator (the first account, an Admin), user and user2 (Users).

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="memos";
distribution_title="Memos";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/memos/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/memos/args/arg-memos.sh || exit 1 ;

shift $#;

memos_build ;
