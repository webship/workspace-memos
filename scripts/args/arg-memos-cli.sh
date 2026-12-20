#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Memos project in this workspace.')
parser.add_argument('-m', '--memos',
                    default="_none_",
                    help='A command of the app\'s own binary in the web container, with its arguments (its data folder is added where the command takes one). A value that starts with a dash is joined to the flag with =. Example: --memos "config plan"')
parser.add_argument('-r', '--restart',
                    action='store_true',
                    default=False,
                    help='Start the app again.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the web container\'s log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the app holds (the accounts, each account\'s notes, comments, archived and pinned notes and reactions, the instance\'s sign-up and access settings), to compare test runs.')
parser.add_argument('-t', '--tidy',
                    action='store_true',
                    default=False,
                    help='Remove the notes and comments a stopped test run may leave (they start with "Webship test").')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts administrator, user and user2 again (their passwords back, their made-up notes).')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Remove the default accounts user and user2 from the app (the first administrator stays: the instance needs one).')
ARGEOF
