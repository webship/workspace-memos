#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Add the site script of the step pack (the accounts, their made-up notes, the counts and the tidy-up). Without it the app as it comes: its first visitor makes the administrator on its own page.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, make the default accounts: administrator (the first account, an Admin), user and user2 (Users), with the workspace\'s shared password and a few made-up notes each. What the test scenarios sign in as.')
parser.add_argument('-v', '--memos-version',
                    default="",
                    help='The release of the notes app, 26.11.3 (the current one) by default. Example: --memos-version 26.11.3')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the app in a browser when it is ready.')
ARGEOF
