#!/usr/bin/env bash

# Shopware for the Webship Workspace: build a shop of the open-source e-commerce platform (its Community Edition, MIT),
# add its default accounts, give it the free demo catalogue its step pack is proven on, and wire that step pack into
# the testing setup.
#
# Placed by `plugins.sh --install shopware` in core/scripts/plugins/shopware/functions/, where bootstrap sources it with
# the core's own functions. A shop is a project of the DDEV type `shopware6` (nginx, PHP, MariaDB); everything runs in
# its containers (`ddev composer …`, `ddev exec bin/console …`, `ddev mysql …`), never on the host.
#
# The edition: the Community Edition only. The builder installs the open-source production template and the free demo
# catalogue (swag/demo-data, MIT) from Packagist, installs no paid or commercial extension, and signs in to no account
# of the vendor and no store.
#
# The project: the web container runs a worker for the shop's message queue (its mails, its indexing), and the
# administration's own worker is off. The builder writes the plugin's claim, .ddev/config.shopware.yaml (a DDEV config
# overlay that carries that worker), so the dashboard knows a shop from another project. The shop runs in production
# mode (APP_ENV=prod), as a live shop runs; --dev runs it in development mode. DDEV would write APP_ENV=dev into
# .env.local at every start, so the builder turns DDEV's settings management off and writes .env.local itself.
#
# The accounts go through the shop's own Admin API, by the plugin's site script (webship/shopware-site.php in the
# project), which reads its answers, the passwords among them, on stdin: never on a command line.
#
# Its CLI is `bin/console` in the web container, through the plugin's tool:
#   bash cmd-tools-shopware-console.sh <shop> --run "cache:clear"
#
# Four names are the ones the core's tools look for:
#   set_shopware_users          the default accounts                (cmd-tools-add-users.sh <project> shopware)
#   add_shopware_users          create them through the Admin API   (the same tool, and --add-users of the builder)
#   cancel_shopware_users       delete them                         (cmd-tools-cancel-users.sh <project> shopware)
#   testing_configure_shopware  the step pack in the testing stack  (cmd-tools-testing.sh <project>)

# The step pack a shop is tested with, and the release line it is required at.
readonly SHOPWARE_STEPS_PACKAGE='@webship-js/shopware-steps';
readonly SHOPWARE_STEPS_VERSION='^2.0.0';

# The releases the builder installs, the ones the step pack is proven on: the production template, and the free demo
# catalogue (MIT) of the sample data.
readonly SHOPWARE_RELEASE='6.7.17.0';
readonly SHOPWARE_DEMO_DATA='2.1.0';

# The role of the default account "editor": the products only. Its privileges are the ones the administration saves
# for a role with "Products: All" (scripts/catalogue-editor-privileges.json of the plugin).
readonly SHOPWARE_EDITOR_ROLE='Catalogue editor';

# The default accounts, the ones a scenario signs in as: two of the administration (an administrator, and a catalogue
# editor that works on the products only) and a customer of the storefront, which signs in with its e-mail address.
# Accounts are configuration, created once on the shop; a test suite never creates or deletes one.
function set_shopware_users() {
  users=(administrator editor customer);
  user_administrator_name='administrator' ;
  user_administrator_mail='administrator@example.com' ;
  user_administrator_password='dD.123123ddd' ;
  user_administrator_role='administrator' ;
  user_administrator_first='Ada' ;
  user_administrator_last='Administrator' ;
  user_editor_name='editor' ;
  user_editor_mail='editor@example.com' ;
  user_editor_password='dD.123123ddd' ;
  user_editor_role="${SHOPWARE_EDITOR_ROLE}" ;
  user_editor_first='Eddie' ;
  user_editor_last='Editor' ;
  user_customer_name='customer@example.com' ;
  user_customer_mail='customer@example.com' ;
  user_customer_password='dD.123123ddd' ;
  user_customer_role='customer' ;
  user_customer_first='Casey' ;
  user_customer_last='Customer' ;
}

# The runtime of the project in this folder, or of a new build (--runtime, else the workspace's setting, else DDEV).
# A core without the runtime layer has DDEV only.
function shopware_runtime() {
  if declare -f runtime_of > /dev/null ; then runtime_of ; else echo 'ddev' ; fi
}

# The address of the shop in this folder.
function shopware_url() {
  echo "https://${PROJECT_NAME}.ddev.site" ;
}

# Is this folder a shop of this plugin? A project the plugin claims (.ddev/config.shopware.yaml) with the platform's
# core in its Composer packages.
function shopware_is_project() {
  local project_path="$1";
  [ -f "${project_path}/.ddev/config.shopware.yaml" ] || return 1 ;
  grep -q '"shopware/core"' "${project_path}/composer.json" 2>/dev/null ;
}

# Go to the project a tool was asked about, or say why not.
function shopware_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! shopware_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a shop of this plugin: a project it claims (.ddev/config.shopware.yaml) with shopware/core in its composer.json." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# The plugin's site script and the editor role's privileges in the project (webship/), fresh from the plugin.
function shopware_refresh_script() {
  mkdir -p webship \
    && cp "${WORKSPACE_SCRIPTS}/plugins/shopware/shopware-site.php" webship/shopware-site.php \
    && cp "${WORKSPACE_SCRIPTS}/plugins/shopware/catalogue-editor-privileges.json" webship/catalogue-editor-privileges.json ;
}

# The site script in the web container, with what is piped in on its stdin.
function shopware_site() {
  ddev exec "php webship/shopware-site.php $1" ;
}

# The plugin's claim on a DDEV project: a DDEV config overlay named after the plugin, which carries the worker of the
# shop's message queue (its mails, its indexing) and its scheduled tasks.
function shopware_write_claim() {
  mkdir -p .ddev && cat > .ddev/config.shopware.yaml <<'YAMLEOF'
# Written by the Webship Workspace's Shopware plugin: this project is a shop of the Community Edition. The dashboard
# reads this file as the plugin's claim. The worker consumes the shop's message queue (its mails, its indexing).
web_extra_daemons:
  - name: "messenger"
    command: "while true; do php bin/console messenger:consume async low_priority --time-limit=300 --memory-limit=256M -q; sleep 1; done"
    directory: /var/www/html
YAMLEOF
  # The containers stay within a size a laptop can give: the web container 2 GB, the database 1 GB.
  cat > .ddev/docker-compose.memory.yaml <<'YAMLEOF'
services:
  web:
    mem_limit: 2g
  db:
    mem_limit: 1g
YAMLEOF
}

# .env.local of the shop, written by the builder (DDEV's settings management is off): the database of the DDEV project,
# the shop's address, the mailer (DDEV's Mailpit in the web container) and the mode.
function shopware_write_env() {
  local base_url="$1" app_env="$2" ;
  cat > .env.local <<ENVEOF
DATABASE_URL="mysql://db:db@db:3306/db"
APP_ENV="${app_env}"
APP_URL="${base_url}"
MAILER_DSN="smtp://127.0.0.1:1025?encryption=&auth_mode="
ENVEOF
  # The administration's own worker stays off: the worker of the web container consumes the queue.
  mkdir -p config/packages && cat > config/packages/zz-webship.yaml <<'YAMLEOF'
shopware:
  admin_worker:
    enable_admin_worker: false
YAMLEOF
}

# The answers of the site script, as JSON on its stdout: the account it signs in as (the workspace account, or on a
# fresh install the installer's), and the accounts, the role and the customers of the lines it reads on its stdin.
# A line: kind|name|e-mail|password|first name|last name|role, the kind "admin", "staff" or "customer".
function shopware_answers() {
  local login_name="$1" ;
  # The program goes on the command line (-c) and the lines on its stdin: a here-document would take the stdin's place.
  python3 -c "$(cat <<'PYEOF'
import json, sys
login_name, privileges_file, editor_role = sys.argv[1:4]
lines = [l for l in sys.stdin.read().splitlines() if l.strip()]
# The first line is the login: its password.
login_password = lines.pop(0)
answers = {"login": {"username": login_name, "password": login_password}, "roles": [], "accounts": [], "customers": []}
for line in lines:
    kind, name, mail, password, first, last, role = (line.split("|", 6) + [""] * 7)[:7]
    if kind == "customer":
        answers["customers"].append({"email": mail, "password": password, "firstName": first, "lastName": last,
                                     "street": "1 Example Street", "zipcode": "10115", "city": "Berlin", "number": "WS-10001"})
    else:
        account = {"username": name, "firstName": first, "lastName": last, "email": mail, "password": password, "admin": kind == "admin"}
        if kind == "staff" and role:
            account["role"] = role
            if role == editor_role and not answers["roles"]:
                answers["roles"].append({"name": editor_role, "description": "Works on the products only.",
                                         "privileges": json.load(open(privileges_file))})
        answers["accounts"].append(account)
print(json.dumps(answers))
PYEOF
)" "${login_name}" "${WORKSPACE_SCRIPTS}/plugins/shopware/catalogue-editor-privileges.json" "${SHOPWARE_EDITOR_ROLE}" ;
}

# The default accounts as lines for shopware_answers (loaded by set_shopware_users).
function shopware_user_lines() {
  local user user_name user_mail user_password user_role user_first user_last kind ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password";
    user_role="user_${user}_role"; user_first="user_${user}_first"; user_last="user_${user}_last";
    case "${!user_role}" in
      administrator) kind='admin' ;;
      customer) kind='customer' ;;
      *) kind='staff' ;;
    esac
    printf '%s|%s|%s|%s|%s|%s|%s\n' "${kind}" "${!user_name}" "${!user_mail}" "${!user_password}" "${!user_first:-${!user_name}}" "${!user_last:-User}" "${!user_role}" ;
  done
}

# The workspace account's first and last names, from its name.
function shopware_account_line() {
  printf 'admin|%s|%s|%s|%s|%s|administrator\n' "${account_name}" "${account_mail:-${account_name}@example.com}" "${account_pass}" "${account_name}" 'Workspace' ;
}

# The sample data the step pack is proven on: the free demo catalogue (MIT): six products (one with twelve variants),
# nine categories, the payment and shipping methods, properties and manufacturers.
function shopware_demo_data() {
  ddev composer require "swag/demo-data:${SHOPWARE_DEMO_DATA}" --no-interaction < /dev/null || return 1 ;
  ddev exec "bin/console plugin:refresh -q && bin/console plugin:install --activate SwagPlatformDemoData" < /dev/null || return 1 ;
}

# Build a shop from nothing: the production template at the release above, installed (the workspace account its
# administrator); with --add-users the default accounts; with --demo-data the demo catalogue.
function shopware_build() {
  trim_project_name ;
  local base_url runtime app_env='prod' ;
  local php_version="${PHP_VERSION:-${site_php_version:-8.4}}" ;

  runtime="$(cd "${WORKSPACE_ROOT}/${doc_name}" && shopware_runtime)" ;
  if [ "${RUNTIME:-_none_}" != '_none_' ] && [ "${RUNTIME}" != "${runtime}" ] ; then
    echo "--runtime ${RUNTIME} needs a Webship Workspace with the container runtimes: update the workspace, or build on DDEV." ;
    exit 1 ;
  fi
  if [ "${runtime}" != 'ddev' ] ; then
    echo "Shopware builds on DDEV for now (--runtime ddev), not on ${runtime}: that runtime is not proven for it yet. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${DEMO_DATA}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--demo-data needs --install." ;
    exit 1 ;
  fi
  if [ "${INSTALL}" == 'yes' ] && [[ "${account_name}" =~ ^(administrator|editor)$ ]] ; then
    echo "The workspace account is named ${account_name}, as one of the default accounts (administrator, editor): give the workspace account another name. Nothing was changed." ;
    exit 1 ;
  fi
  [ "${DEV_MODE}" == 'yes' ] && app_env='dev' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd ${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME} || exit 1 ;

  ddev config --project-type=shopware6 --docroot=public --project-name=${PROJECT_NAME} --database=mariadb:11.4 \
    --webserver-type=nginx-fpm --nodejs-version=$(ddev_nodejs_version) --php-version=${php_version} --auto < /dev/null || exit 1 ;
  shopware_write_claim || exit 1 ;
  base_url="$(shopware_url)" ;
  ddev_up start -y || exit 1 ;

  echo "The production template ${SHOPWARE_RELEASE} (the Community Edition)." ;
  ddev composer create-project "shopware/production:${SHOPWARE_RELEASE}" --no-interaction < /dev/null \
    || { echo "The production template could not be downloaded." ; exit 1 ; } ;
  # DDEV would write APP_ENV=dev into .env.local at every start: the builder writes the file itself.
  ddev config --disable-settings-management=true < /dev/null > /dev/null || exit 1 ;
  shopware_write_env "${base_url}" "${app_env}" || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "Installing the shop (the storefront at ${base_url})." ;
    ddev exec "bin/console system:install --basic-setup --create-database --drop-database --force" < /dev/null \
      || { echo "The install failed: its error is above." ; exit 1 ; } ;
    if [ "${DEMO_DATA}" == 'yes' ] ; then
      echo "The demo catalogue swag/demo-data ${SHOPWARE_DEMO_DATA} (MIT)." ;
      shopware_demo_data || { echo "The demo catalogue could not be added." ; exit 1 ; } ;
    fi
    ddev exec "bin/console cache:clear -q" < /dev/null ;
    ddev restart < /dev/null > /dev/null || exit 1 ;
    shopware_refresh_script || exit 1 ;
    # The workspace account becomes the administrator; the installer's own account (admin, password shopware) goes,
    # unless the workspace account is that one, which then gets the workspace password.
    echo "The workspace account (${account_name}) as an administrator." ;
    { echo 'shopware' ; shopware_account_line ; } | shopware_answers admin | shopware_site configure > /dev/null \
      || { echo "The workspace account could not be written." ; exit 1 ; } ;
    if [ "${account_name}" != 'admin' ] ; then
      { printf '%s\n' "${account_pass}" ; printf 'admin|admin|||||administrator\n' ; } | shopware_answers "${account_name}" | shopware_site cancel > /dev/null \
        || { echo "The installer's account (admin) could not be deleted." ; exit 1 ; } ;
    fi
    if [ "${ADD_USERS}" == 'yes' ] ; then
      set_shopware_users ;
      add_shopware_users ;
      cd ${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME} || exit 1 ;
    fi
    ddev exec "bin/console cache:clear -q" < /dev/null ;
  else
    [ "${ADD_USERS}" == 'yes' ] && echo "--add-users needs --install." ;
  fi

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "${doc_name} ${PROJECT_NAME} has been installed: the shop $(ddev composer show shopware/core 2>/dev/null < /dev/null | awk '$1 == "versions" {print $NF}') in ${app_env} mode$( [ "${DEMO_DATA}" == 'yes' ] && echo ', with the demo catalogue')." ;
    echo "Go to ${base_url} for the storefront, and to ${base_url}/admin to log in as ${account_name}." ;
    [ "${ADD_USERS}" == 'yes' ] && echo "The default accounts: administrator and editor (administration), customer@example.com (storefront)." ;
  else
    echo "${doc_name} ${PROJECT_NAME} has the shop's code, not installed: bash cmd-shopware-project.sh ${PROJECT_NAME} --install builds it again, installed." ;
  fi

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch /admin ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Create the default accounts through the Admin API (the site script, the passwords on its stdin), signed in as the
# workspace account: the role "Catalogue editor" for editor, and the customer with an address in Berlin. An account
# that is already there gets its password and role back. The list is loaded by the caller (set_shopware_users).
function add_shopware_users() {
  shopware_enter_project || return 1 ;
  shopware_refresh_script || return 1 ;
  local user user_name user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";
  done
  { printf '%s\n' "${account_pass}" ; shopware_user_lines ; } | shopware_answers "${account_name}" | shopware_site configure || return 1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Delete the default accounts (the role stays).
function cancel_shopware_users() {
  shopware_enter_project || return 1 ;
  shopware_refresh_script || return 1 ;
  local user user_name ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  { printf '%s\n' "${account_pass}" ; shopware_user_lines ; } | shopware_answers "${account_name}" | shopware_site cancel ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# What the shop holds, as JSON: products, categories, customers, orders, promotions, roles and accounts.
function shopware_counts() {
  local table out='{' sep='' n ;
  for table in product category customer order promotion acl_role user ; do
    n="$(ddev mysql -N -B -e "SELECT COUNT(*) FROM \`${table}\`" < /dev/null 2>/dev/null | tr -d '\r')" ;
    out="${out}${sep}\"${table}\": ${n:-null}" ; sep=', ' ;
  done
  echo "${out}}" ;
}

# The plugin's tool: `bin/console` in the web container, what the shop holds, and the tidy-up after a stopped run.
function shopware_console_tool() {
  trim_project_name ;
  shopware_enter_project || exit 1 ;
  if [ -n "${RUN}" ] ; then
    ddev exec "bin/console ${RUN}" < /dev/null ;
    exit $? ;
  fi
  if [ "${COUNTS}" == 'yes' ] ; then
    shopware_counts ;
    exit $? ;
  fi
  if [ "${TIDY}" == 'yes' ] ; then
    shopware_refresh_script || exit 1 ;
    printf '%s\n' "${account_pass}" | shopware_answers "${account_name}" | shopware_site tidy ;
    exit $? ;
  fi
  ddev exec "bin/console --version" < /dev/null ;
}

# The step pack in the testing stack of a shop. The core's testing_configure calls this in the project folder once
# webship-js is scaffolded and before the dependencies are installed; for a project that is not one it changes nothing.
# Every part is skipped when it is already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_shopware() {
  local project_path="$1";
  shopware_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Shopware: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Shopware step pack (${SHOPWARE_STEPS_PACKAGE} ${SHOPWARE_STEPS_VERSION}).";
  set_shopware_users ;
  local registry="" user user_name user_password user_role area ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_password="user_${user}_password"; user_role="user_${user}_role";
    area='administration' ; [ "${!user_role}" == 'customer' ] && area='storefront' ;
    registry="${registry}${user}|${!user_name}|${!user_password}|${area}"$'\n' ;
  done

  python3 - "${project_path}" "${SHOPWARE_STEPS_PACKAGE}" "${SHOPWARE_STEPS_VERSION}" 'SHOP' "${registry}" <<'PYEOF' || return 1
import json, os, re, sys

project, pack, version, prefix, registry = sys.argv[1:6]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

# The pack's step definitions, after webship-js's own.
if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    anchor = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if anchor:
        src = src[:anchor.end()] + '\n' + anchor.group(1) + line + src[anchor.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        src = src[:default.end()] + '\n' + pad + "// Work in progress and the assertions that must fail stay out of a normal run.\n" \
            + pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail'," + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*manager:", src, re.M):
    additions += [
        pad + "// The account that removes what a scenario made (orders, guest customers, products and promotions named",
        pad + "// \"Test …\"), through the shop's Admin API: an administrator.",
        pad + "manager: 'administrator',",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of this shop (the default accounts:",
        pad + "// cmd-tools-add-users.sh <project> shopware), in its area: the administration, or the storefront (a customer,",
        pad + "// signed in with its e-mail address). Override one with %s_<HANDLE>_USER and %s_<HANDLE>_PASSWORD." % (prefix, prefix),
        pad + "users: {",
    ]
    for handle, username, password, area in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { username: process.env.%s_USER || '%s', password: process.env.%s_PASSWORD || '%s', area: '%s' }," % (handle, env, username, env, password, area))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# A project whose package.json says "type": "module": cucumber.js becomes an ES module that exports the same default
# profile, and tests/ gets a package.json that keeps it CommonJS.
if pkg.get('type') == 'module':
    if re.search(r"^module\.exports\s*=\s*\{", src, re.M) and not re.search(r"^export default ", src, re.M):
        src = re.sub(r"^module\.exports\s*=\s*\{", "// The project's package.json says \"type\": \"module\": this file is an ES module, the profiles stay as they were.\nconst config = {", src, count=1, flags=re.M)
        src = src.rstrip() + '\n\nexport default config.default;\n'
        print('  cucumber.js: an ES module (the package.json of the project says "type": "module")')
    tests_pkg = project + '/tests/package.json'
    if not os.path.exists(tests_pkg):
        os.makedirs(project + '/tests', exist_ok=True)
        open(tests_pkg, 'w').write(json.dumps({'type': 'commonjs'}, indent=2) + '\n')
        print('  tests/package.json: the step definitions under tests/ stay CommonJS')

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature for the shop, as the project's site.feature, never over a feature of the project's own.
  local feature="${WORKSPACE_SCRIPTS}/plugins/shopware/site.feature" ;
  local target="${project_path}/tests/features/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${target}" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${target}" \
      && echo "  tests/features/site.feature: a first feature for the shop" ;
  fi

  # The scenarios sign in as the default accounts: make sure the shop has them.
  ( add_shopware_users > /dev/null ) && echo "  the shop's default accounts are there (${users[*]})" ;
}
