/**
 * Baserow for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/baserow/ (with the site script that talks to a
 * site's own API, and the first feature of a site), and its AI items (ai/ in this
 * package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the command in AI Commands, the
 * prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the Build list because it is a
 * cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other. What register() adds is what
 * the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A Baserow site is a generic DDEV project: the plugin claims it with .ddev/config.baserow.yaml,
 * and the core's tools call its functions under baserow.
 */
export const PLATFORM = 'baserow';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-baserow-project.sh', 'cmd-tools-baserow-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['baserow-site-builder', 'baserow-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['baserow-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['baserow-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['baserow-build-and-test', 'baserow-scenarios-for-an-area'];

/** What the assistant is told about Baserow in this workspace. */
export function assistantContext(): string {
  return [
    'Baserow (a plugin, @webship.co/workspace-baserow): a site is built with',
    '`bash cmd-baserow-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the no-code database\'s open-source edition from the official all-in-one image baserow/baserow (3.0.2 by default, with `--baserow-version`),',
    'as a service of a generic DDEV project (capped at 2 GB, it uses about 1.5 GB), at https://<name>.ddev.site;',
    '`--install` makes its first account administrator (staff, the instance\'s admin pages);',
    '`--add-users` adds the accounts member (a member of the workspace Webship) and non_member (in no workspace), each @example.com,',
    'the workspace Webship (administrator its admin) and its database Webship with the table Orders (Customer, Status, Total; five rows).',
    '`bash cmd-tools-baserow-cli.sh <name>` says what the site is; `--baserow-cli "<command>"` runs the site\'s own management CLI in its container,',
    '`--restart` restarts it, `--logs` shows its log, `--counts` says what it holds, `--tidy` removes what a stopped test run left,',
    '`--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Baserow step pack; `--run` runs the suite.',
    `For Baserow work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the free open-source edition: never a licence key, a premium or enterprise feature, or a sign-in to any vendor service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
