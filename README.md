# @webship.co/workspace-appsmith

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-appsmith) · [GitHub](https://github.com/webship/workspace-appsmith) · [Issues](https://github.com/webship/workspace-appsmith/issues) · [Releases](https://github.com/webship/workspace-appsmith/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Appsmith for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
site of the open-source low-code app builder in containers (its Community Edition from the official image
`appsmith/appsmith-ce`, at the current release, as a service of the project), a tool that runs the site's own CLI
(`appsmithctl`), the default accounts, a workspace with each account in its role and a test app made through the
site's own setup form and API, the [Appsmith step pack](https://github.com/webship/appsmith-steps) wired into the
workspace's testing setup, and its AI items (two agents, a skill, a command and two prompts), each listed in the
workspace folder of its kind.

The workspace is container-based (DDEV by default): an Appsmith site is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file
of its own (`.ddev/config.appsmith.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
Keycloak plugin runs its server: a generic project with the platform's official image as a service, behind the
project's web server.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-appsmith --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate appsmith --with-needs                        # plugins.appsmith in settings.yml
bash core/scripts/plugins.sh --install appsmith                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure appsmith                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require appsmith --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove appsmith` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-appsmith-project.sh`, `cmd-tools-appsmith-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `appsmith-site-builder`, `appsmith-tester` | `ai-agents/` |
| The skill `appsmith-scenarios` | `ai-skills/` |
| The command `/appsmith-test` | `ai-commands/` |
| The prompts `appsmith-build-and-test`, `appsmith-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate appsmith --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install appsmith
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
the site, its databases and the script that talks to its API are the containers'. The plugin asks for no command of
its own on the machine. Its sites run on DDEV, the workspace's default runtime; the builder does not offer the other
runtimes of the workspace yet.

The machine needs room: the official image is about 2.5 GB on disk, and a site uses about 1.5 GB of memory (its
container is capped at 3 GB). Start a site only with at least its peak plus 2 GB of memory free.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-appsmith-project.sh` | The builder, in the Build list as **Appsmith (the Community Edition, with its test app)**, installed into every sites folder |
| `commands/cmd-tools-appsmith-cli.sh` | `appsmithctl` and the run of a site: what the site is, an appsmithctl command, a restart, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-appsmith.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_appsmith_users`, `add_appsmith_users`, `cancel_appsmith_users`, `testing_configure_appsmith`) |
| `scripts/args/arg-appsmith.sh`, `arg-appsmith-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/app/appsmith-site.py` | The step pack's site script: the first account, the accounts, the workspace and the test app, the counts and the tidy of a site through its own setup form and API, run in the web container, the password on its standard input |
| `scripts/app/webship-orders.json` | The test app "Webship Orders" (the step pack's own), which the site script imports and deploys |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/appsmith-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/appsmith-tester.md` | The agent that writes and runs scenarios with the Appsmith step pack |
| `ai/skills/appsmith-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/appsmith-test.md` | The slash command `/appsmith-test <site>`: set up, match every step, run, report |
| `ai/prompts/appsmith-build-and-test.md`, `appsmith-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Appsmith here |
| `features/appsmith.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a PHP platform

An Appsmith site is one container with its own server, its own databases and its own editor, and DDEV has no project
type for it. The plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | Appsmith |
| --- | --- | --- |
| Project | `--project-type=wordpress`, nginx and PHP | `--project-type=generic --webserver-type=nginx-fpm --docroot=public --omit-containers=db`: the web server passes every request on to the site's service (`.ddev/nginx_full/nginx-site.conf`), with the upgrade its live connections need; no database of the container tool's own |
| Recognised by | The DDEV project type | The file `.ddev/config.appsmith.yaml`: where the site's service answers, its release, its address, whether it was installed, and the plugin's claim on the project |
| The site | PHP of the web image | The official image `appsmith/appsmith-ce:<release>` as the service `appsmith` (`.ddev/docker-compose.appsmith.yaml`), capped at 3 GB, telemetry off, its mail to the project's mail catcher |
| Getting the code | `wp core download` | The image: nothing is built |
| Install | `wp core install` | `--install`: the first account through the site's own setup form |
| Database | The container tool's | The site's own, in a volume of the project |
| Accounts | WP-CLI | The site's sign-up form and API, by a script in the web container, the password on its standard input |
| Removing it | `ddev delete` | The same, and the volume goes with the project |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`appsmith`) |

No public domain, no hosted service, no paid edition and no account anywhere: the site answers at
`https://<name>.ddev.site` through the container tool's router. The sample datasources the site offers are hosted
outside: the plugin and its test app never use them.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of Appsmith (the build makes them with its own tools).

| User | Role in Appsmith | What they can do |
| --- | --- | --- |
| `administrator` | Administrator | Workspace, members, admin settings |
| `developer` | Developer | Builds and deploys apps |
| `viewer` | App Viewer | Uses deployed apps |

Roles as Appsmith documents them: https://docs.appsmith.com/advanced-concepts/granular-access-control/reference/default-roles

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-appsmith-project.sh appsmithsite --install --add-users                              # the current release, v2.8.1
bash cmd-appsmith-project.sh appsmithsite --appsmith-version v2.8.1 --install --add-users    # a release of the official image
bash cmd-appsmith-project.sh appsmithbare                                                    # the site as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The site's first account, `administrator@example.com`, the instance's administrator, made through its setup form. Without it the site comes as it is, and the browser shows its setup page |
| `--add-users` | With `--install`: the accounts developer and viewer, the workspace Webship with each account in its role, and the test app Webship Orders, deployed |
| `--appsmith-version <vX.Y.Z>` | The release tag of the official image, `v2.8.1` (the current one) by default |
| `--launch` | Open the site when it is ready |

The site answers at `https://appsmithsite.ddev.site`, its mail catcher at `https://appsmithsite.ddev.site:8026`. A
project of the same name is deleted first, with its volume.

A build takes about two minutes once the image is on the machine (pulling it the first time takes longer); the site
then uses about 1.5 GB of memory. Check the free memory and disk first (`free -g`, `df -h /`), and build one site at a
time on a machine others use.

### Work on a site

```bash
bash cmd-tools-appsmith-cli.sh appsmithsite                              # release, addresses, accounts
bash cmd-tools-appsmith-cli.sh appsmithsite --appsmithctl "backup"       # a command of appsmithctl in the site's container
bash cmd-tools-appsmith-cli.sh appsmithsite --appsmithctl="--help"       # options alone: joined to the flag with =
bash cmd-tools-appsmith-cli.sh appsmithsite --restart                    # restart the project and wait for the site
bash cmd-tools-appsmith-cli.sh appsmithsite --logs                       # the end of the site's log
bash cmd-tools-appsmith-cli.sh appsmithsite --counts                     # what the site holds: workspaces, apps, members
bash cmd-tools-appsmith-cli.sh appsmithsite --tidy                       # remove what a stopped test run left
bash cmd-tools-appsmith-cli.sh appsmithsite --add-users                  # the default accounts, the workspace, the test app
bash cmd-tools-appsmith-cli.sh appsmithsite --cancel-users               # take developer and viewer out of the workspace
```

`appsmithctl` runs in the site's container (`backup`, `restore`, `export_db`, `import_db`, ...). A value of
`--appsmithctl` that starts with a dash (options alone, as `--help`) is joined to the flag with `=`, or the tool takes
it for an option of its own.

### The default accounts

| Account | Address | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | the instance's administrator (the first account), Administrator of Webship | `administrator` |
| `developer` | `developer@example.com` | Developer of Webship: builds and deploys its apps | `developer` |
| `viewer` | `viewer@example.com` | App Viewer of Webship: uses its deployed apps | `viewer` |

Each account has the password of the workspace's other default lists and signs in with its email address. They are
made through the site's own sign-up form and API, by the site script run in the web container (the password on its
standard input: never on a command line or in a file), which puts an account's role in the workspace back when it is
there already. With them come the workspace Webship and the test app Webship Orders (a table of orders, a form, a
dialog, two pages), deployed. A sign-up gives each account a workspace of its own too.

The site has no way to delete an account: **cancel** takes developer and viewer out of the workspace Webship; the
first account stays the administrator. They are for local sites and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh appsmithsite appsmith       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh appsmithsite appsmith
```

A site built without `--install` has no first account, and so no place for the default accounts: the tools say so and
change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh appsmithsite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh appsmithsite --run            # run the suite in the container
bash cmd-tools-testing.sh appsmithsite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For an Appsmith site it also adds `@webship-js/appsmith-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the manager account that
removes what a scenario made, the workspace of the test app, the browser messages that are not the app's fault (a
bug-report script the site loads from outside, and the editor's note on git), the users registry (the handles above, by their email
addresses, overridable with `CMS_<HANDLE>_EMAIL` and `CMS_<HANDLE>_PASSWORD`), the tags that keep the pack's
assertions that must fail out of a normal run, and the site's address in place of the starter's
`http://localhost:8080`. It places `tests/features/site.feature` when the project has none, and makes sure the default
accounts, the workspace and the test app are in a site with its first account once it answers again (installing the
webship-js add-on restarts the project, and the site with it). Run it again and it adds what is missing and keeps what
you changed.

Until `@webship-js/appsmith-steps` is on npm, give the testing setup its tarball (`npm pack` of the pack) with
`bash cmd-tools-testing.sh appsmithsite --add-steps <path to the tarball>`, then run the setup again.

A scenario of your own reads like this one, from the step pack's phrases (the skill `appsmith-scenarios` lists them
by area):

```gherkin
Feature: The orders app
  Scenario: A user finds an order and opens its details
    Given I am a logged in user with the "viewer" user
    And I am using the app "Webship Orders" of the workspace "Webship"
    When I search the app table for "Delta"
    And I select the app table row with "Delta Books"
    And I press the app button "Show details"
    Then the app should show the dialog "Order 4 for Delta Books"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `appsmith-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `appsmith-tester` | Set the testing stack up, look at the pages in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `appsmith-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the default accounts and the test app |
| Command | `/appsmith-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `appsmith-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `appsmith-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh appsmith-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh appsmith-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh appsmith-test --install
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

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/appsmith.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
