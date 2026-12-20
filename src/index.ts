/**
 * Memos for Webship Workspace: a platform plugin (the open-source, self-hosted notes app).
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/memos/ (with the first feature of an app), and its
 * AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the
 * command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the
 * Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other.
 * What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A Memos app is a DDEV project of type generic: the plugin claims it with
 * .ddev/config.memos.yaml, and the core's tools call its functions under memos.
 */
export const PLATFORM = 'memos';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-memos-project.sh', 'cmd-tools-memos-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['memos-site-builder', 'memos-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['memos-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['memos-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['memos-build-and-test', 'memos-scenarios-for-an-area'];

/** What the assistant is told about Memos in this workspace. */
export function assistantContext(): string {
  return [
    'Memos (a plugin, @webship.co/workspace-memos): an app of the open-source, self-hosted notes app is built with',
    '`bash cmd-memos-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the official release binary (26.11.3 by default, with `--memos-version`), checked against the release\'s checksums,',
    'served as a daemon of a DDEV project of type generic (no database container: the data is in a SQLite file of the app; the web container capped at 1 GB) at https://<name>.ddev.site.',
    '`--install` adds the site script of the step pack @webship-js/memos-steps (the accounts and their made-up notes, the counts, the tidy-up);',
    '`--add-users` makes the accounts administrator (the first account, an Admin), user and user2 (Users) with the workspace\'s shared password, and a few notes each.',
    '`bash cmd-tools-memos-cli.sh <name>` says what the app is; `--memos "<command>"` runs a command of the binary in the web container,',
    '`--restart` starts the app again, `--logs` shows its log, `--counts` says what the app holds, `--tidy` removes what a stopped test run left,',
    '`--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Memos step pack; `--run` runs the suite.',
    `For Memos work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source app: never a hosted service or a sign-in to any vendor.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
