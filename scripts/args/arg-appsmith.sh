#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the site: make its first account, administrator@example.com, the instance\'s administrator. Without it the site comes as it is, and the browser shows its setup page.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the other default accounts (developer, viewer), the workspace Webship with each account in its role (Administrator, Developer, App Viewer), and the test app Webship Orders, deployed: what the test scenarios log in as and use.')
parser.add_argument('-v', '--appsmith-version',
                    default="",
                    help='The release tag of the official image appsmith/appsmith-ce, v2.8.1 (the current one) by default. Example: --appsmith-version v2.8.1')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site in a browser when it is ready.')
ARGEOF
