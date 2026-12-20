# @webship.co/workspace-memos

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-memos) · [GitHub](https://github.com/webship/workspace-memos) · [Issues](https://github.com/webship/workspace-memos/issues) · [Releases](https://github.com/webship/workspace-memos/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Memos for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
app of Memos, the open-source, self-hosted notes app, in containers (the official release binary, checked against the
release's checksums, with its data in SQLite, and the site script of the step pack: the default accounts and a few
made-up notes each), a tool that runs the binary's commands, a restart, the log, the counts, the tidy-up and the
accounts on an app, the default accounts, the [Memos step pack](https://github.com/webship/memos-steps) wired into
the workspace's testing setup, and its AI items (two agents, a skill, a command and two prompts), each listed in the
workspace folder of its kind.

The workspace is container-based (DDEV by default): a Memos app is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its apps with a file of
its own (`.ddev/config.memos.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its app the way the
workspace's other single-binary plugins do: a generic project whose web container serves the app as a daemon.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-memos --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate memos --with-needs                        # plugins.memos in settings.yml
bash core/scripts/plugins.sh --install memos                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure memos                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require memos --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove memos` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-memos-project.sh`, `cmd-tools-memos-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `memos-site-builder`, `memos-tester` | `ai-agents/` |
| The skill `memos-scenarios` | `ai-skills/` |
| The command `/memos-test` | `ai-commands/` |
| The prompts `memos-build-and-test`, `memos-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate memos --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install memos
```

Everything the builder runs for an app runs in containers, through the container tool the workspace already needs:
the download of the release binary and its checksum, npm (which fetches the site script from the step pack's package),
the app and its site script run in the web container. The plugin asks for no command of its own on the machine. Its
apps run on DDEV, the workspace's default runtime; the builder does not offer the other runtimes of the workspace yet.

An app is one web container with Node.js 24 (for the site script), capped at 1 GB (the app takes about 60 MB), and no
database container: the app keeps its data in a SQLite file of its own (`data/`).

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-memos-project.sh` | The builder, in the Build list as **Memos (the self-hosted notes app, with its accounts and made-up notes)**, installed into every sites folder |
| `commands/cmd-tools-memos-cli.sh` | The run of an app: what the app is, a command of its binary, a restart, its log, what it holds, the tidy-up after a stopped test run, the default accounts |
| `scripts/functions/fun-memos.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_memos_users`, `add_memos_users`, `cancel_memos_users`, `testing_configure_memos`) |
| `scripts/args/arg-memos.sh`, `arg-memos-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature an app gets when testing is set up |
| `ai/agents/memos-site-builder.md` | The agent that builds and maintains apps with these commands |
| `ai/agents/memos-tester.md` | The agent that writes and runs scenarios with the Memos step pack |
| `ai/skills/memos-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real app, three example features |
| `ai/commands/memos-test.md` | The slash command `/memos-test <site>`: set up, match every step, run, report |
| `ai/prompts/memos-build-and-test.md`, `memos-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Memos here |
| `features/memos.feature` | Scenarios for the dashboard's own browser suite |

The site script itself (`site/` of `@webship-js/memos-steps`) is not copied here: the builder takes it from the step
pack's package at the release line it pins (`^2.0.0`), so the app the workspace builds is the one the pack's CI proves.
`MEMOS_STEPS_SOURCE=<a package tarball or a checkout of the pack>` takes it from there instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a CMS

A notes app in one binary, and DDEV has no project type for it. The plugin keeps the shape of the reference and
changes only this:

| | WordPress (the reference) | Memos |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic`, no database container |
| Recognised by | The DDEV project type | The file `.ddev/config.memos.yaml`: the app as a daemon of the web container, the router's port, the release, and the plugin's claim on the project |
| Getting the code | `wp core download` | The release binary of the app (`--memos-version`, 26.11.3 by default) for the container's architecture, checked against the release's `checksums.txt` |
| Install | `wp core install` | The app sets itself up on its first start; `--install` adds the site script of the step pack |
| Database | MariaDB | None: the app keeps its data in a SQLite file of its own (`data/`) |
| Accounts | WP-CLI | A file only its owner reads, which the site script reads and deletes: the first administrator the way the app's own first-admin page makes it, the others by it, all through the app's REST API (never on a command line of the host) |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`memos`) |

No public domain and no account anywhere: the app answers at `https://<name>.ddev.site` through the container tool's
router. Memos is under the MIT licence.

## Users and roles

The app has two roles: an Admin manages the members and the instance's settings; a User writes and reads notes.

| User | Role | What they can do |
| --- | --- | --- |
| `administrator` | Admin, the instance's first account | Its notes, the members and the instance's settings |
| `user` | User | Its notes; reads another account's notes for signed-in users and everyone |
| `user2` | User | The same: the second account, so a scenario shows what one may read of the other's notes |

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build an app

```bash
cd ~/workspace/dev
bash cmd-memos-project.sh memossite --install --add-users                            # the current release, 26.11.3
bash cmd-memos-project.sh memossite --memos-version 26.11.3 --install --add-users    # a release of the app
bash cmd-memos-project.sh memosbare                                                  # the app as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The site script of the step pack (`bin/site.mjs`: the accounts and their notes, the counts, the tidy-up). Without it the app as it comes: its first visitor makes the administrator on the app's own page |
| `--add-users` | With `--install`: the accounts administrator, user and user2, and a few made-up notes each |
| `--memos-version <X.Y.Z>` | The release of the app, `26.11.3` (the current one) by default |
| `--launch` | Open the app when it is ready |

The app answers at `https://memossite.ddev.site`. A project of the same name is deleted first. A build takes about a
minute.

### Work on an app

```bash
bash cmd-tools-memos-cli.sh memossite                              # release, address, what it holds
bash cmd-tools-memos-cli.sh memossite --memos "config plan"        # a command of the binary, in the web container
bash cmd-tools-memos-cli.sh memossite --memos "version"
bash cmd-tools-memos-cli.sh memossite --restart                    # the app started again
bash cmd-tools-memos-cli.sh memossite --logs                       # the end of the web container's log
bash cmd-tools-memos-cli.sh memossite --counts                     # the accounts, their notes, the instance's settings
bash cmd-tools-memos-cli.sh memossite --tidy                       # the notes a stopped test run left ("Webship test …")
bash cmd-tools-memos-cli.sh memossite --add-users                  # the default accounts again
bash cmd-tools-memos-cli.sh memossite --cancel-users               # remove user and user2
```

A value of `--memos` that starts with a dash is joined to the flag with `=`, or the tool takes it for an option of
its own. The tool adds the app's data folder to the commands that read the instance (`config plan`, `apply`,
`state`).

### The default accounts

| Account | Role | Handle in the tests |
| --- | --- | --- |
| `administrator` | Admin, the instance's first account | `administrator` |
| `user` | User | `user` |
| `user2` | User | `user2` |

Each account signs in with its username and the password of the workspace's other default lists. They are written
from a file only its owner reads, which the site script reads and deletes (never on a command line of the host), each
with a few made-up notes the step pack's features read. **Cancel** removes `user` and `user2`; the first administrator
stays (the instance needs one to be managed at all), and the tool says so. They are for local apps and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for an app this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh memossite memos       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh memossite memos
```

The plugin's name has no dash, so the core's cancel tool finds `cancel_memos_users` as it is (workspace#1154 does
not touch it). An app built without `--install` has no site script: the tools say so and change nothing.

### Test an app

```bash
bash cmd-tools-testing.sh memossite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh memossite --run            # run the suite in the container
bash cmd-tools-testing.sh memossite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a Memos app it also adds `@webship-js/memos-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the users registry (the
handles above, overridable with `CMS_<HANDLE>_USERNAME` and `_PASSWORD`), the manager account that puts the
instance's settings back, the console noise the app makes that is not a fault (a page without a session asks who is
signed in, and the browser logs the 401), the tags that keep the pack's assertions that must fail out of a normal
run, and the app's address in place of the starter's `http://localhost:8080`. It places `tests/features/site.feature`
when the project has none, and makes sure the default accounts are in an app with the site script. Run it again and it
adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `memos-scenarios` lists them
by area):

```gherkin
Feature: What another account may read
  Scenario: A note for the signed-in users, and one for me only
    Given I am a logged in user with the "user" user
    And I go to the timeline
    When I post the note "Webship test for the team" for "Signed-in users"
    And I post the note "Webship test for me" for "Only me"
    Given I am a logged in user with the "user2" user
    When I go to the notes of "user"
    Then I should see the note "Webship test for the team"
    And I should not see the note "Webship test for me"
```

`tests/features/site.feature` and the features of the step pack pass on an app built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `memos-site-builder` | Build, maintain or remove an app with the commands above, in containers only |
| Agent | `memos-tester` | Set the testing stack up, look at the app in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `memos-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real app, and three features that pass on an app with the default accounts and their notes |
| Command | `/memos-test <site> [feature or @tag]` | Run the suite of an app from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `memos-build-and-test` | Start a session that builds an app, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `memos-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of an app |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh memos-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh memos-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh memos-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/memos.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
