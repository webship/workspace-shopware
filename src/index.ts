/**
 * Shopware for Webship Workspace: a platform plugin for the open-source e-commerce platform (its Community Edition).
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/shopware/ (with the PHP script the builder runs in
 * the web container through the shop's own Admin API, the privileges of the editor role, and the first feature of a
 * shop's testing setup), and its AI items (ai/ in this package) in the folder of their kind. What register() adds is
 * what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/** The plugin's name: a shop is a shopware6 project the plugin claims (.ddev/config.shopware.yaml), with shopware/core in its composer.json. */
export const PLATFORM = 'shopware';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-shopware-project.sh', 'cmd-tools-shopware-console.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['shopware-site-builder', 'shopware-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['shopware-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['shopware-test'];

/** The prompt the installer places in the AI Prompts folder: a whole launch command for a new session. */
export const PROMPTS = ['shopware-build-and-test'];

/** What the assistant is told about Shopware shops in this workspace. */
export function assistantContext(): string {
  return [
    'Shopware (a plugin, @webship.co/workspace-shopware), the open-source e-commerce platform, its Community Edition only: a shop is built with',
    '`bash cmd-shopware-project.sh <name> --install --add-users --demo-data` from a sites folder (dev, test, sandboxes, demos):',
    'the production template 6.7.17.0 the plugin pins, on a DDEV project of the type shopware6 (nginx, PHP 8.4, MariaDB 11.4) at https://<name>.ddev.site,',
    'its administration at /admin, its mail catcher on port 8026, in production mode (`--dev` for development mode), with a worker for its message queue.',
    'A shop is heavy (the web container up to 2 GB, the database 1 GB): build one at a time.',
    '`--install` makes the workspace account an administrator; `--add-users` adds administrator and editor (the role "Catalogue editor") of the administration and the customer customer@example.com of the storefront;',
    '`--demo-data` adds the free demo catalogue swag/demo-data 2.1.0 (MIT).',
    'Its CLI: `bash cmd-tools-shopware-console.sh <name> --run "<console command>"` (cache:clear), `--counts` says what the shop holds, `--tidy` removes what a stopped test run left.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the shop step pack; `--run` runs the suite.',
    `For Shopware shops hand over to the agent \`${AGENTS[0]}\`, for testing one to \`${AGENTS[1]}\`.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <shop>\``).join(', ')} in ai-commands/ and the prompt ${PROMPTS.map((a) => `\`${a}\``).join(', ')} in ai-prompts/.`,
    'Never install a paid or commercial extension or sign in to an account of the vendor; never run php, composer, npm or bin/console on the host for a project.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  if (typeof api.addAssistantContext === 'function') api.addAssistantContext(assistantContext);
}
