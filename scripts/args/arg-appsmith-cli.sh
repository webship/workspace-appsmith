#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Appsmith project in this workspace.')
parser.add_argument('-c', '--appsmithctl',
                    default="_none_",
                    help='A command of appsmithctl, the site\'s own CLI, and its options, run in the site\'s container. A value that starts with a dash is joined to the flag with =. Example: --appsmithctl "backup", --appsmithctl "export_db" or --appsmithctl="--help"')
parser.add_argument('--restart',
                    action='store_true',
                    default=False,
                    help='Restart the project and wait for the site.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the site\'s log (its server, its databases and its editor).')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (the workspaces, their apps with their pages, the members of Webship), through its API.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove what a stopped test run may leave: the apps and the workspaces named "Webship test ...".')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts (developer, viewer) through the site\'s sign-up form, and put the workspace Webship, each account\'s role in it and the test app Webship Orders back.')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Take the default accounts developer and viewer out of the workspace Webship (the site has no way to delete an account; the administrator stays).')
ARGEOF
