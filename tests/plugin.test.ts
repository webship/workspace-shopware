import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

import { register, assistantContext, PLATFORM, COMMANDS, AGENTS } from '../src/index';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const read = (f: string) => fs.readFileSync(path.join(PKG, f), 'utf8');
const manifest = JSON.parse(read('package.json')).workspacePlugin;
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-shopware.sh');
const PHP = spawnSync('php', ['-v'], { encoding: 'utf8' }).status === 0;

/** Bash with the plugin's functions loaded, in a folder; its output and status. */
function bash(script: string, cwd: string, env: Record<string, string> = {}) {
  const r = spawnSync('bash', ['-c', `source "${FUNCTIONS}" ; ${script}`], { cwd, encoding: 'utf8', env: { ...process.env, ...env } });
  return { status: r.status, out: `${r.stdout}${r.stderr}` };
}

/** A new empty folder, removed when the tests end. */
const made: string[] = [];
function folder(): string {
  const d = fs.mkdtempSync(path.join(os.tmpdir(), 'shopware-plugin-'));
  made.push(d);
  return d;
}
test.after(() => { for (const d of made) fs.rmSync(d, { recursive: true, force: true }); });

test('the manifest names the platform, and every file it names ships', () => {
  assert.strictEqual(manifest.name, PLATFORM);
  const named = [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args, ...manifest.scripts.machine,
    ...manifest.ai.agents, ...manifest.ai.skills, ...manifest.ai.commands, ...manifest.ai.prompts, ...manifest.features];
  for (const f of named) assert.ok(fs.existsSync(path.join(PKG, f)), `${f} is in the package`);
  assert.deepStrictEqual(manifest.commands.files.map((f: string) => path.basename(f)), COMMANDS);
  assert.deepStrictEqual(manifest.ai.agents.map((f: string) => path.basename(f, '.md')), AGENTS);
  assert.deepStrictEqual(manifest.commands.types, ['sites'], 'the commands go to sites folders only');
  assert.deepStrictEqual(Object.keys(manifest.typeActions), ['shopware6'], 'the menus of a shopware6 project');
  const files: string[] = JSON.parse(read('package.json')).files;
  for (const f of named) assert.ok(files.includes(f.split('/')[0]), `${f} is published with the package`);
});

test('the machine files land beside the functions, under the names the functions read', () => {
  const functions = read('scripts/functions/fun-shopware.sh');
  for (const f of manifest.scripts.machine) {
    assert.ok(functions.includes(`\${WORKSPACE_SCRIPTS}/plugins/shopware/${path.basename(f)}`), `the functions read ${path.basename(f)} where the installer puts it`);
  }
});

test('every command finds the workspace by itself, names its folder, and sources its args from where the installer puts them', () => {
  for (const f of manifest.commands.files) {
    const src = read(f);
    assert.match(src, /^#!\/usr\/bin\/env bash/, `${f} is a bash script`);
    assert.match(src, /WORKSPACE_SCRIPTS="\$\{WORKSPACE_SCRIPTS:-\$\(cd "\$\(dirname "\$\{BASH_SOURCE\[0\]\}"\)\/\.\.\/core\/scripts" && pwd\)\}"/, `${f} locates the tooling from its own path`);
    assert.match(src, /workspace\.__WORKSPACE__\.settings\.yml/, `${f} loads the settings of the folder it is installed into`);
    assert.match(src, /source \$\{WORKSPACE_SCRIPTS\}\/plugins\/shopware\/args\/arg-[a-z-]+\.sh \|\| exit 1 ;/, `${f} reads its arguments from the plugin's args`);
    const last = src.trim().split('\n').pop() as string;
    assert.match(read('scripts/functions/fun-shopware.sh'), new RegExp(`^function ${last.replace(/ ;$/, '')}\\(\\)`, 'm'), `${f} ends by calling a function the plugin defines`);
  }
  assert.match(read('commands/cmd-shopware-project.sh'), /^# workspace-name: Shopware/m, 'the builder carries the name the Build list shows');
});

test('the help of each command asks for nothing and changes nothing', () => {
  const args = read('scripts/args/arg-shopware.sh');
  for (const flag of ['--install', '--add-users', '--demo-data', '--dev', '--launch', '--php-version', '--runtime']) {
    assert.match(args, new RegExp(`'${flag}'`), `the builder has ${flag}`);
  }
  for (const flag of ['--run', '--counts', '--tidy']) assert.match(read('scripts/args/arg-shopware-console.sh'), new RegExp(`'${flag}'`), `the tool has ${flag}`);
  for (const f of manifest.scripts.args) {
    const src = read(f);
    assert.strictEqual((src.match(/parser\.add_argument\(/g) || []).length, (src.match(/help=/g) || []).length, `${f}: every option says what it does`);
    // The dashboard's Build form reads a help in single quotes: one in double quotes is drawn without its text.
    assert.doesNotMatch(src, /help="/, `${f}: every help is in single quotes, as the Build form reads it`);
    for (const help of src.match(/help='[^']*'\)/g) || []) assert.match(help, /'\)$/, 'no help is cut short by an apostrophe');
  }
});

test('every shell script parses', () => {
  for (const f of [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args]) {
    const r = spawnSync('bash', ['-n', path.join(PKG, f)], { encoding: 'utf8' });
    assert.strictEqual(r.status, 0, `${f}: ${r.stderr}`);
  }
});

test('the site script parses', { skip: PHP ? false : 'no php on this machine (the workspace runs PHP in containers only); the CI runner has one' }, () => {
  const r = spawnSync('php', ['-l', path.join(PKG, 'scripts', 'shopware-site.php')], { encoding: 'utf8' });
  assert.strictEqual(r.status, 0, r.stdout + r.stderr);
});

test('the functions carry the names the core\'s tools look for, pin the releases, keep to the Community Edition, and run in containers', () => {
  const src = read('scripts/functions/fun-shopware.sh');
  for (const fn of ['set_shopware_users', 'add_shopware_users', 'cancel_shopware_users', 'testing_configure_shopware', 'shopware_build', 'shopware_is_project', 'shopware_console_tool']) {
    assert.match(src, new RegExp(`^function ${fn}\\(\\) \\{`, 'm'), `${fn} is defined`);
  }
  assert.match(src, /SHOPWARE_RELEASE='6\.7\.17\.0'/);
  assert.match(src, /SHOPWARE_DEMO_DATA='2\.1\.0'/);
  assert.match(src, /"shopware\/production:\$\{SHOPWARE_RELEASE\}"/, 'the open-source production template');
  assert.match(src, /--project-type=shopware6/);
  assert.match(src, /--nodejs-version=\$\(ddev_nodejs_version\)/, 'the build runs the Node.js of the workspace rule');
  assert.match(src, /--disable-settings-management=true/, 'DDEV does not turn the shop to dev mode at every start');
  assert.match(src, /config\.shopware\.yaml/, 'the plugin claims its projects');
  assert.match(src, /messenger:consume/, 'a worker consumes the message queue');
  assert.match(src, /mem_limit: 2g/, 'the web container is capped');
  assert.doesNotMatch(src, /store\.shopware|account\.shopware|SHOPWARE_STORE|swag\/(?!demo-data)/i, 'no store, no account of the vendor, no other extension of the vendor');
  assert.doesNotMatch(src, /^\s*(php|composer|npm) /m, 'nothing runs on the host');
  assert.doesNotMatch(src, /ddev stop -y/, 'ddev stop takes no -y');
});

test('the default accounts: two of the administration and a customer of the storefront', () => {
  const r = bash('set_shopware_users ; echo "${users[*]}|$user_administrator_role|$user_editor_role|$user_customer_name|$user_customer_role"', PKG);
  assert.strictEqual(r.out.trim(), 'administrator editor customer|administrator|Catalogue editor|customer@example.com|customer');
});

test('the accounts travel to the site script on its input as JSON, never on a command line', () => {
  // The privileges file is read from where the installer puts it; here the plugin's own copy stands in.
  const scripts = folder();
  fs.mkdirSync(path.join(scripts, 'plugins', 'shopware'), { recursive: true });
  fs.copyFileSync(path.join(PKG, 'scripts', 'catalogue-editor-privileges.json'), path.join(scripts, 'plugins', 'shopware', 'catalogue-editor-privileges.json'));
  const ok = bash('set_shopware_users ; { echo "login-secret" ; shopware_user_lines ; } | shopware_answers ws-admin', PKG, { WORKSPACE_SCRIPTS: scripts });
  assert.strictEqual(ok.status, 0, ok.out);
  const answers = JSON.parse(ok.out);
  assert.deepStrictEqual(answers.login, { username: 'ws-admin', password: 'login-secret' });
  assert.deepStrictEqual(answers.accounts.map((a: any) => [a.username, a.admin, a.role || '']), [['administrator', true, ''], ['editor', false, 'Catalogue editor']]);
  assert.strictEqual(answers.roles.length, 1);
  assert.ok(answers.roles[0].privileges.includes('product:read'), 'the role works on the products');
  assert.deepStrictEqual(answers.customers.map((c: any) => [c.email, c.city]), [['customer@example.com', 'Berlin']]);
  const src = read('scripts/functions/fun-shopware.sh');
  assert.doesNotMatch(src, /shopware_site [a-z]+ [^|]*\$\{?(account_pass|user_)/, 'no password on the command line of the site script');
  assert.match(read('scripts/shopware-site.php'), /stream_get_contents\(STDIN\)/, 'the site script reads its answers on stdin');
  // The sync route refuses the entity "user" to the script's token: an account is deleted by its own route.
  assert.match(read('scripts/shopware-site.php'), /call\('DELETE', "\/api\/user\/\{\$id\}"/, 'an account is deleted by its own route');
  assert.match(src, /could not be deleted\." ; exit 1/, 'the build stops when the installer\'s account stays');
});

test('the build refuses what it should before anything is changed', () => {
  const d = folder();
  fs.mkdirSync(path.join(d, 'dev'));
  const stubs = 'trim_project_name() { : ; } ; runtime_of() { echo docker ; } ; drop_database() { echo DROPPED ; } ;';
  const other = bash(`${stubs} WORKSPACE_ROOT="${d}" doc_name=dev PROJECT_NAME=s1 RUNTIME=_none_ shopware_build`, d);
  assert.notStrictEqual(other.status, 0);
  assert.match(other.out, /builds on DDEV for now/);
  assert.doesNotMatch(other.out, /DROPPED/, 'nothing was removed');
  const ddev = 'trim_project_name() { : ; } ; runtime_of() { echo ddev ; } ; drop_database() { echo DROPPED ; } ;';
  const demo = bash(`${ddev} WORKSPACE_ROOT="${d}" doc_name=dev PROJECT_NAME=s1 DEMO_DATA=yes INSTALL=no shopware_build`, d);
  assert.match(demo.out, /--demo-data needs --install/);
  assert.doesNotMatch(demo.out, /DROPPED/);
  const taken = bash(`${ddev} WORKSPACE_ROOT="${d}" doc_name=dev PROJECT_NAME=s1 INSTALL=yes account_name=editor shopware_build`, d);
  assert.match(taken.out, /give the workspace account another name/);
  assert.doesNotMatch(taken.out, /DROPPED/);
});

const SCAFFOLD = [
  'module.exports = {',
  '  default: {',
  '    require: [',
  "      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.",
  "      'tests/step-definitions/**/*.js',",
  '    ],',
  "    paths: ['tests/features/**/*.feature'],",
  '    worldParameters: {',
  "      launchUrl: process.env.LAUNCH_URL || 'https://shopsite.ddev.site',",
  '    },',
  '  },',
  '};',
  '',
].join('\n');

test('the testing setup adds the pack, the users registry with its areas and the manager once, and keeps what is there', () => {
  const root = folder();
  const scripts = path.join(root, 'core', 'scripts');
  fs.mkdirSync(path.join(scripts, 'plugins', 'shopware'), { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing', 'site.feature'), path.join(scripts, 'plugins', 'shopware', 'site.feature'));
  const dir = path.join(root, 'dev', 'shopsite');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), 'name: shopsite\ntype: shopware6\ndocroot: public\n');
  fs.writeFileSync(path.join(dir, '.ddev', 'config.shopware.yaml'), 'web_extra_daemons: []\n');
  fs.writeFileSync(path.join(dir, 'composer.json'), JSON.stringify({ require: { 'shopware/core': '6.7.17.0' } }));
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'shopsite', devDependencies: { 'webship-js': '^2.0.20' } }, null, 2));
  // The accounts are added through the shop's container: here a stand-in.
  const run = () => bash(`add_shopware_users() { return 0 ; } ; testing_configure_shopware "${dir}"`, dir, { WORKSPACE_SCRIPTS: scripts });
  const first = run();
  assert.strictEqual(first.status, 0, first.out);
  const cucumber = fs.readFileSync(path.join(dir, 'cucumber.js'), 'utf8');
  const pkg = JSON.parse(fs.readFileSync(path.join(dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/shopware-steps'], '^2.0.0');
  assert.ok(cucumber.includes("'node_modules/@webship-js/shopware-steps/tests/step-definitions/**/*.js',"), 'the pack is in');
  assert.ok(cucumber.indexOf('@webship-js/shopware-steps') > cucumber.indexOf('node_modules/webship-js/'), 'after webship-js\'s own');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /manager: 'administrator',/);
  assert.match(cucumber, /administrator: \{ username: process\.env\.SHOP_ADMINISTRATOR_USER \|\| 'administrator', password: process\.env\.SHOP_ADMINISTRATOR_PASSWORD \|\| '[^']+', area: 'administration' \},/);
  assert.match(cucumber, /editor: \{ username: process\.env\.SHOP_EDITOR_USER \|\| 'editor', password: [^}]+, area: 'administration' \},/);
  assert.match(cucumber, /customer: \{ username: process\.env\.SHOP_CUSTOMER_USER \|\| 'customer@example\.com', password: [^}]+, area: 'storefront' \},/);
  assert.match(cucumber, /launchUrl: process\.env\.LAUNCH_URL \|\| 'https:\/\/shopsite\.ddev\.site'/, 'the address stays');
  assert.strictEqual(fs.readFileSync(path.join(dir, 'tests', 'features', 'site.feature'), 'utf8'), read('testing/site.feature'), 'the shop\'s first feature');
  // A second run changes nothing.
  const second = run();
  assert.strictEqual(second.status, 0);
  assert.strictEqual(fs.readFileSync(path.join(dir, 'cucumber.js'), 'utf8'), cucumber, 'a second run leaves cucumber.js as it was');
  // A project that is not a shop of this plugin is left alone.
  fs.rmSync(path.join(dir, '.ddev', 'config.shopware.yaml'));
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  assert.strictEqual(run().status, 0);
  assert.strictEqual(fs.readFileSync(path.join(dir, 'cucumber.js'), 'utf8'), SCAFFOLD, 'another project keeps its cucumber.js');
});

test('each agent is a definition the AI Agents folder can list: named after its file, described, on the fable model', () => {
  const tester = read('ai/agents/shopware-tester.md');
  assert.match(tester, /Never create or delete an account in a suite/);
  assert.match(tester, /No platform name in a step phrase/);
  assert.match(tester, /in a browser first/);
});

test('register() adds the assistant context and nothing else', () => {
  const calls: string[] = [];
  const api: any = { name: 'shopware', addAssistantContext: (fn: () => string) => calls.push(fn()) };
  register(api);
  assert.strictEqual(calls.length, 1);
  assert.strictEqual(calls[0], assistantContext());
  for (const c of COMMANDS) assert.ok(calls[0].includes(c), `the assistant is told about ${c}`);
  for (const a of AGENTS) assert.ok(calls[0].includes(a), `the assistant is told about ${a}`);
  assert.match(calls[0], /Community Edition only/);
});

test('the docs say container-based, name only what ships, and carry no personal value', () => {
  const docs = ['README.md', ...manifest.ai.agents, 'scripts/functions/fun-shopware.sh'];
  for (const f of docs) {
    const src = read(f);
    assert.doesNotMatch(src, /DDEV-only/i, `${f}: the workspace is container-based, DDEV by default`);
    assert.doesNotMatch(src, /\/home\/(?!YOUR_USER)[a-z]/, `${f} carries no personal path`);
    const mails = src.match(/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[a-z]{2,}/g) || [];
    for (const m of mails) assert.match(m, /@example\.(com|org)$/, `${f}: ${m} is not an example address`);
  }
  for (const c of COMMANDS) assert.ok(read('README.md').includes(c), `the README lists ${c}`);
});
