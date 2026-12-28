# @webship.co/workspace-baserow

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-baserow) · [GitHub](https://github.com/webship/workspace-baserow) · [Issues](https://github.com/webship/workspace-baserow/issues) · [Releases](https://github.com/webship/workspace-baserow/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Baserow for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
site of the open-source no-code database in containers (its open-source edition from the official all-in-one image
`baserow/baserow`, at the current release, as a service of the project), a tool that runs the site's own management
CLI, the default accounts in their roles, a workspace with a database and a test table made through the site's own
API, the [Baserow step pack](https://github.com/webship/baserow-steps) wired into the
workspace's testing setup, and its AI items (two agents, a skill, a command and two prompts), each listed in the
workspace folder of its kind.

The workspace is container-based (DDEV by default): a Baserow site is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file
of its own (`.ddev/config.baserow.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
workspace's other image-based plugins run theirs: a generic project with the platform's official image as a service, behind the
project's web server.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-baserow --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate baserow --with-needs                        # plugins.baserow in settings.yml
bash core/scripts/plugins.sh --install baserow                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure baserow                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require baserow --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove baserow` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-baserow-project.sh`, `cmd-tools-baserow-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `baserow-site-builder`, `baserow-tester` | `ai-agents/` |
| The skill `baserow-scenarios` | `ai-skills/` |
| The command `/baserow-test` | `ai-commands/` |
| The prompts `baserow-build-and-test`, `baserow-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate baserow --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install baserow
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
the site, its database and the script that talks to its API are the containers'. The plugin asks for no command of
its own on the machine. Its sites run on DDEV, the workspace's default runtime; the builder does not offer the other
runtimes of the workspace yet.

The machine needs room: the official all-in-one image is about 2 GB on disk, and a site uses about 1.5 GB of memory
(its container is capped at 2 GB; `memory` in `core/config/plugin.baserow.settings.yml`, such as `1g`, sets another cap).
Start a site only with at least its peak plus 2 GB of memory free.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-baserow-project.sh` | The builder, in the Build list as **Baserow (the open-source edition, with its test table)**, installed into every sites folder |
| `commands/cmd-tools-baserow-cli.sh` | The site's own management CLI and the run of a site: what the site is, a CLI command, a restart, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-baserow.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_baserow_users`, `add_baserow_users`, `cancel_baserow_users`, `testing_configure_baserow`) |
| `scripts/args/arg-baserow.sh`, `arg-baserow-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/app/baserow-site.py` | The step pack's site script: the accounts, the workspace Webship and its members, the database Webship with the table Orders, the counts and the tidy of a site through its own API, run in the web container, the password on its standard input |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/baserow-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/baserow-tester.md` | The agent that writes and runs scenarios with the Baserow step pack |
| `ai/skills/baserow-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/baserow-test.md` | The slash command `/baserow-test <site>`: set up, match every step, run, report |
| `ai/prompts/baserow-build-and-test.md`, `baserow-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Baserow here |
| `features/baserow.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a PHP platform

A Baserow site is a Python and Node.js application with its own database, workers and cache, and DDEV has no project
type for it. The plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | Baserow |
| --- | --- | --- |
| Project | `--project-type=wordpress`, nginx and PHP | `--project-type=generic --webserver-type=nginx-fpm --docroot=public --omit-containers=db`: the web server passes every request on to the site's service (`.ddev/nginx_full/nginx-site.conf`), with the upgrade its live connection needs, and answers the container tool's own health check; no database container of the container tool's own |
| Recognised by | The DDEV project type | The file `.ddev/config.baserow.yaml`: where the site's service answers, its release, its address, whether it was installed, and the plugin's claim on the project |
| The site | PHP of the web image | The official all-in-one image `baserow/baserow:<release>` as the service `baserow` (`.ddev/docker-compose.baserow.yaml`), capped at 2 GB with one worker of each kind, with a key of its own made for each build |
| Getting the code | `wp core download` | The image: nothing is built |
| Install | `wp core install` | The site sets up its database on its first start (a few minutes; the builder waits on its API, not on the image's own health check); `--install` makes the first account `administrator` through the API |
| Database | The container tool's | Inside the image, in a volume of the project |
| Accounts | WP-CLI | The site's own API, by a script in the web container, the password on its standard input |
| Test data | WP-CLI | The workspace, its members, the database and the table Orders through the site's API |
| Removing it | `ddev delete` | The same, and the volume goes with the project |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`baserow`) |

No public domain, no hosted service, no licence key, no premium or enterprise feature and no account anywhere: the site
answers at `https://<name>.ddev.site` through the container tool's router. Baserow's open-source edition is under the
MIT licence; the `premium/` and `enterprise/` parts of the image need a licence key and are not used. The plugin only
runs its official image.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of Baserow (the build
makes them with the site's own API). The open-source edition has two workspace roles, Admin and Member; the other
roles belong to the paid editions and are not used.

| User | Role in Baserow | What they can do |
| --- | --- | --- |
| `administrator` | Staff account, Admin of the workspace "Webship" | Everything: the instance's admin pages, the workspace's members and settings, its data |
| `member` | Member of the workspace "Webship" | The workspace's databases, tables, rows, fields and views; not its members, not the admin pages |
| `non_member` | An account in no workspace | Nothing of the workspace "Webship" |

Roles as Baserow documents them: https://baserow.io/user-docs/permissions-overview

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-baserow-project.sh baserowsite --install --add-users                              # the current release, 3.0.2
bash cmd-baserow-project.sh baserowsite --baserow-version 3.0.2 --install --add-users     # a release of the official image
bash cmd-baserow-project.sh baserowbare                                                    # the site as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The site's first account, `administrator` (`administrator@example.com`, staff), made through the site's API. Without it the site has no account, and the first one to sign up becomes its staff account |
| `--add-users` | With `--install`: the accounts member and non_member, the workspace Webship (administrator its admin, member a member) and its database Webship with the table Orders (Customer, Status, Total; five rows) |
| `--baserow-version <X.Y.Z>` | The release tag of the official image, `3.0.2` (the current one) by default |
| `--launch` | Open the site when it is ready |

The site answers at `https://baserowsite.ddev.site`. A project of the same name is deleted first, with its volumes.

`ddev config`, `ddev start` and `ddev restart` run one at a time on the machine: the builder and its tool hold the
lock the dashboard and the core's ddev wrapper hold (`.ddev-router.lock` in the workspace folder; `WORKSPACE_DDEV_LOCK`
names another file), so two builds never recreate DDEV's router at once. The builder waits for the site by asking it
again, not by sleeping. Two optional keys in `core/config/plugin.baserow.settings.yml` set how long: `wait` (the
seconds it waits for the site to answer, 900 by default) and `lock_wait` (the seconds it waits for the lock, 1800).

A build takes about five minutes once the image is on the machine (the first start sets up the database; pulling the
image the first time takes longer); the site then uses about 1.5 GB of memory. Check the free memory and disk first (`free -g`, `df -h /`), and build one site
at a time on a machine others use.

The first start leaves out the import of Baserow's templates, which races the set-up of the database; load them later with `bash cmd-tools-baserow-cli.sh baserowsite --baserow-cli sync_templates`.

### Work on a site

```bash
bash cmd-tools-baserow-cli.sh baserowsite                              # release, address, accounts
bash cmd-tools-baserow-cli.sh baserowsite --baserow-cli "showmigrations core"   # a command of the site's own management CLI in its container
bash cmd-tools-baserow-cli.sh baserowsite --baserow-cli="--help"      # options alone: joined to the flag with =
bash cmd-tools-baserow-cli.sh baserowsite --restart                    # restart the project and wait for the site
bash cmd-tools-baserow-cli.sh baserowsite --logs                       # the end of the site's log
bash cmd-tools-baserow-cli.sh baserowsite --counts                     # what the site holds: users, workspaces, members, tables, fields, views, rows
bash cmd-tools-baserow-cli.sh baserowsite --tidy                       # remove what a stopped test run left
bash cmd-tools-baserow-cli.sh baserowsite --add-users                  # the default accounts, the workspace Webship and the table Orders
bash cmd-tools-baserow-cli.sh baserowsite --cancel-users               # delete member and non_member
```

The site's management CLI (`./baserow.sh backend-cmd manage`) runs in the site's container (`showmigrations`, ...). A value of `--baserow-cli`
that starts with a dash (options alone, as `--help`) is joined to the flag with `=`, or the tool takes it for an
option of its own.

### The default accounts

| Account | Address | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | Staff, Admin of the workspace Webship | `administrator` |
| `member` | `member@example.com` | Member of Webship | `member` |
| `non_member` | `non_member@example.com` | In no workspace | `non_member` |

Each account has the password of the workspace's other default lists and signs in with its email address. They are
made through the site's own API, by the site script run in the web container (the password on its standard input:
never on a command line or in a file), which leaves an account that is there already as it is. A new account's
questions and guided tours are answered once. With them come the workspace Webship (member joins it by an invitation
it accepts), its database Webship and the table Orders: the fields Customer (the primary field), Status (a single
select: New, Paid, Shipped) and Total (a number), with five rows.

**Cancel** deletes member and non_member through the site's API; the first account stays. They are for local sites and
for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh baserowsite baserow       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh baserowsite baserow
```

A site built without `--install` has not the workspace's first account: the tools say so and change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh baserowsite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh baserowsite --run            # run the suite in the container
bash cmd-tools-testing.sh baserowsite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a Baserow site it also adds `@webship-js/baserow-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the manager account that
removes what a scenario made, the browser messages that are not the app's fault (a refused sign-in's or sign-up's
400 or 401), the users registry (the handles above, overridable with
`CMS_<HANDLE>_USERNAME`, `_EMAIL` and `_PASSWORD`), the tags that keep the pack's assertions that must fail out of a
normal run, and the site's address in place of the starter's `http://localhost:8080`. It places
`tests/features/site.feature` when the project has none, and makes sure the default accounts, the workspace Webship and the
table Orders are in a site with its first account once it answers again (installing the webship-js add-on restarts
the project, and the site with it). Run it again and it adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `baserow-scenarios` lists them
by area):

```gherkin
Feature: The orders
  Scenario: A member reads an order's details
    Given I am a logged in user with the "member" user
    When I open the table "Orders" of the database "Webship"
    And I expand the row with "Beta Foods"
    Then the expanded row should show "Paid" in the field "Status"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `baserow-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `baserow-tester` | Set the testing stack up, look at the tables in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `baserow-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the default accounts and the test table |
| Command | `/baserow-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `baserow-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `baserow-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh baserow-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh baserow-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh baserow-test --install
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

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/baserow.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
