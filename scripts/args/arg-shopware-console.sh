#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of a shop of this folder.')
parser.add_argument('-r', '--run',
                    default="",
                    help='A command of the console to run in the web container. Example: --run "cache:clear"')
parser.add_argument('-c', '--counts',
                    action='store_true',
                    default=False,
                    help='Say what the shop holds, as JSON: products, categories, customers, orders, promotions, roles and accounts.')
parser.add_argument('-t', '--tidy',
                    action='store_true',
                    default=False,
                    help='Remove what a stopped test run may leave: the orders, the guest customers, and the products and promotions named Test.')
ARGEOF
