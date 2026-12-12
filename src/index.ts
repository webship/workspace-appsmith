/**
 * Appsmith for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the appsmithctl CLI tool in
 * the sites folders, their functions and argparse under core/scripts/plugins/appsmith/ (with the site script that talks
 * to a site's own API, the test app it imports, and the first feature of a site), and its AI items (ai/ in this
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
 * The plugin's name. An Appsmith site is a generic DDEV project: the plugin claims it with .ddev/config.appsmith.yaml,
 * and the core's tools call its functions under appsmith.
 */
export const PLATFORM = 'appsmith';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-appsmith-project.sh', 'cmd-tools-appsmith-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['appsmith-site-builder', 'appsmith-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['appsmith-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['appsmith-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['appsmith-build-and-test', 'appsmith-scenarios-for-an-area'];

/** What the assistant is told about Appsmith in this workspace. */
export function assistantContext(): string {
  return [
    'Appsmith (a plugin, @webship.co/workspace-appsmith): a site is built with',
    '`bash cmd-appsmith-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the low-code app builder\'s Community Edition from the official image appsmith/appsmith-ce (v2.8.1 by default, with `--appsmith-version`),',
    'as a service of a generic DDEV project capped at 3 GB (it uses about 1.5 GB; the image is about 2.5 GB on disk), at https://<name>.ddev.site;',
    '`--install` makes its first account administrator@example.com (the instance\'s administrator);',
    '`--add-users` adds the accounts developer and viewer, each @example.com, the workspace Webship with each account in its role (Administrator, Developer, App Viewer),',
    'and the test app Webship Orders (a table, a form, a dialog, two pages), deployed.',
    '`bash cmd-tools-appsmith-cli.sh <name>` says what the site is; `--appsmithctl "<command>"` runs the site\'s own CLI in its container (backup, restore, export_db),',
    '`--restart` restarts it, `--logs` shows its log, `--counts` says what it holds, `--tidy` removes what a stopped test run left,',
    '`--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Appsmith step pack; `--run` runs the suite.',
    `For Appsmith work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Never use the sample datasources the site offers (they are hosted outside), and never sign in to any vendor service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
