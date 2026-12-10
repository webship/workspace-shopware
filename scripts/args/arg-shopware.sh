#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, and its name on DDEV (its host name too).')
parser.add_argument('--runtime',
                    dest='RUNTIME',
                    default="_none_",
                    choices=['ddev', 'docker', 'podman', 'kubernetes', 'lando', 'docksal'],
                    help='The container runtime to build on. Shopware is proven on ddev (the default) for now; the builder says so for the others and changes nothing.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the shop: its storefront and its administration, with the workspace account as an administrator.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the default accounts: administrator and editor (a catalogue editor) of the administration, and the customer customer@example.com of the storefront.')
parser.add_argument('-d', '--demo-data',
                    action='store_true',
                    default=False,
                    help='With --install, add the free demo catalogue (swag/demo-data, MIT): products with variants, categories, properties and manufacturers, the content the step pack is proven on.')
parser.add_argument('--dev',
                    dest='DEV_MODE',
                    action='store_true',
                    default=False,
                    help='Run the shop in development mode (APP_ENV=dev). The default is production mode, as a live shop runs.')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the administration in a browser when it is ready.')
parser.add_argument('--php-version',
                    default="8.4",
                    choices=['8.4', '8.3'],
                    help='PHP version for the project container. Example: --php-version 8.3 [default %(default)s]')
ARGEOF
