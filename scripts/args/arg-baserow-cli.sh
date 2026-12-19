#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Baserow project in this workspace.')
parser.add_argument('-c', '--baserow-cli',
                    default="_none_",
                    help='A command of the site\'s own management CLI (baserow.sh backend-cmd manage) and its options, run in the site\'s container. A value that starts with a dash is joined to the flag with =. Example: --baserow-cli "showmigrations core" or --baserow-cli="--help"')
parser.add_argument('--restart',
                    action='store_true',
                    default=False,
                    help='Restart the project and wait for the site.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the site\'s log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (the users, the workspaces with their members, the databases, the tables with their fields, views and rows), through its API.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove what a stopped test run may leave: the rows, fields, views, tables and databases named "Webship test ...".')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts (member, a member of the workspace Webship; non_member, in no workspace) through the site\'s API, and put the workspace Webship and the table Orders back.')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Delete the default accounts member and non_member through the site\'s API (the administrator stays).')
ARGEOF
