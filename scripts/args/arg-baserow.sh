#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Make the site\'s first account administrator (administrator@example.com, staff, the workspace\'s shared password) through its API. Without it the site has no account, and the first one to sign up becomes its staff account.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the default accounts member (a member of the workspace Webship) and non_member (in no workspace), the workspace Webship and its database Webship with the table Orders (five rows): what the test scenarios log in as and use.')
parser.add_argument('-v', '--baserow-version',
                    default="",
                    help='The release tag of the official image baserow/baserow, 3.0.2 (the current one) by default. Example: --baserow-version 3.0.2')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site in a browser when it is ready.')
ARGEOF
