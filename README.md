# @webship.co/workspace-shopware

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-shopware) · [GitHub](https://github.com/webship/workspace-shopware) · [Issues](https://github.com/webship/workspace-shopware/issues) · [Changelog](https://github.com/webship/workspace-shopware/blob/1.0.x/CHANGELOG.md) · [Docs](https://webship.co/docs/webship-workspace/1.0.x/plugins/shopware) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Shopware 6, the open-source e-commerce platform, for the [Webship Workspace](https://github.com/webship/workspace),
container-based (DDEV by default). Only its **Community Edition** (MIT): the plugin installs no paid or commercial
extension and signs in to no account of the vendor and no store. The plugin brings:

- **a builder**, `cmd-shopware-project.sh`: a real shop, the production template 6.7.17.0 (the release the plugin
  pins), on nginx, PHP 8.4 and MariaDB 11.4, in production mode with a worker for its message queue, the workspace
  account an administrator, the default accounts, and the free demo catalogue `swag/demo-data` 2.1.0 (MIT);
- **a tool**, `cmd-tools-shopware-console.sh`: the shop's console (`bin/console`) in the web container, what a shop
  holds, and the tidy-up after a stopped test run;
- **the step pack** [`@webship-js/shopware-steps`](https://github.com/webship/shopware-steps) wired into the
  workspace's testing setup, with a first feature for a shop;
- **AI items** in their folders: two agents, a skill, a command and a prompt.

## Install

From the workspace's root, the same steps as Settings → Plugins:

```bash
bash core/scripts/plugins.sh --require @webship.co/workspace-shopware --with-needs
bash core/scripts/plugins.sh --activate shopware --with-needs
bash core/scripts/plugins.sh --install shopware
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require shopware --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The plugin has nothing to configure.

## What it needs

- A sites folder: one of the `dev`, `test`, `sandboxes` or `demos` plugins. The commands are placed there.
- The AI folders `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`, where its AI items land.
- A container runtime: DDEV (the default). Docker Compose, Podman, Kubernetes, Lando and Docksal are not proven for it
  yet: asked for one, the builder says so and changes nothing.
- Room: a shop is heavy. The web container is capped at 2 GB and the database at 1 GB; a build takes about 1.5 GB of
  disk. Build one shop at a time.
- Downloads with each build: the production template and its Composer packages, and the demo catalogue.

## Build a shop

```bash
cd ~/workspace/sandboxes                      # or dev, test, demos
bash cmd-shopware-project.sh shopwaresite --install --add-users --demo-data
```

The storefront answers at `https://shopwaresite.ddev.site`, the administration at `/admin`, the mail catcher (Mailpit)
on port 8026. It is a DDEV project of the type `shopware6` (nginx, PHP 8.4, MariaDB 11.4). The builder writes
`.ddev/config.shopware.yaml`, the plugin's claim on the project: the dashboard then knows a shop of this plugin, and its
Tests menu offers this plugin's test accounts. The file is a DDEV config overlay that runs the worker of the shop's
message queue (its order mails, its indexing) in the web container; the administration's own worker is off. The
builder turns DDEV's settings management off and writes `.env.local` itself: DDEV would otherwise set the shop to
development mode at every start.

| Flag | What it does |
| --- | --- |
| `--install` | Installs the shop; the workspace account is an administrator, and the installer's own account (`admin`) goes |
| `--add-users` | With `--install`: the default accounts below and the role "Catalogue editor" |
| `--demo-data` | With `--install`: the free demo catalogue |
| `--dev` | Development mode (`APP_ENV=dev`); the default is production mode, as a live shop runs |
| `--php-version 8.4` | The PHP of the web container (8.3 or 8.4) |
| `--runtime ddev` | The container runtime: DDEV, the only one proven for now |
| `--launch` | Open the administration when it is ready |

A project of the same name is deleted first, with its database.

### The default accounts

| Account | Area | Access |
| --- | --- | --- |
| `administrator` (`administrator@example.com`) | administration | an administrator |
| `editor` (`editor@example.com`) | administration | the role "Catalogue editor": the products only |
| `customer@example.com` | storefront | a customer, an address in Berlin, number WS-10001 |

They sign in with the workspace's shared test password; the customer signs in with its e-mail address. The row's Tests
menu, `bash cmd-tools-add-users.sh shopwaresite shopware` and `bash cmd-tools-cancel-users.sh shopwaresite shopware`
add and delete them (the role stays). They are written by the plugin's site script, in the web container, through the
shop's own Admin API, with the passwords on the script's input, never on a command line. The role's privileges are the
ones the administration saves for a role with "Products: All".

### The demo catalogue

`--demo-data` installs `swag/demo-data` 2.1.0 (MIT, from Packagist): six products (one with twelve variants of Colour
and Size), nine categories ("Clothing" with "Women" and "Men", "Free time & electronics"), properties and
manufacturers. The shop's own install brings the payment methods Cash on delivery, Paid in advance and Invoice, and
the shipping methods Standard and Express.

## The tool

```bash
bash cmd-tools-shopware-console.sh shopwaresite                          # the platform's version
bash cmd-tools-shopware-console.sh shopwaresite --counts                 # products, categories, customers, orders, promotions, roles, accounts
bash cmd-tools-shopware-console.sh shopwaresite --run "cache:clear"      # a command of its console, in the web container
bash cmd-tools-shopware-console.sh shopwaresite --tidy                   # orders, guest customers, "Test …" products and promotions a stopped run left
```

## Testing a shop

```bash
bash cmd-tools-testing.sh shopwaresite                                       # webship-js and the step pack
bash cmd-tools-testing.sh shopwaresite --run --path tests/features/site.feature
bash cmd-tools-testing.sh shopwaresite --run                                 # the whole suite
```

The testing setup adds the step pack, the users registry (`administrator`, `editor`, `customer`, each with its area)
and the account that removes what a scenario made, and places a first feature, `tests/features/site.feature`. Run
again, it adds what is missing and keeps what you changed.

## AI items

| Kind | Item | What it is for |
| --- | --- | --- |
| Agent | `shopware-site-builder` | Build, look after and remove shops |
| Agent | `shopware-tester` | Test a shop with webship-js and the step pack |
| Skill | `shopware-scenarios` | The pack's phrases by area, the demo catalogue, the traps, three whole features |
| Command | `shopware-test` | `/shopware-test <shop> [feature or tag]`: set the stack up, run, report |
| Prompt | `shopware-build-and-test` | Build a shop with its accounts and the demo catalogue, then prove it with its first feature |

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of Shopware (the build makes them with its own tools).

| User | Role in Shopware | What they can do |
| --- | --- | --- |
| `administrator` | administrator | Everything |
| `editor` | ACL role Catalogue editor (custom) | Products only |
| `customer` | customer | Storefront account |

Roles as Shopware documents them: https://docs.shopware.com/en/shopware-6-en/settings/system/user

## License

ISC, see [LICENSE](LICENSE). The plugin builds the shop from its own packages; it holds none of its code.

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.
