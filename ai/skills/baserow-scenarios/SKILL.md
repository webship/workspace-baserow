---
name: baserow-scenarios
description: Write webship-js scenarios for a Baserow site of the Webship Workspace from phrases that exist — the Baserow step pack's steps by area (the sign-in and its refusals, the sign-up form's refusals, the workspaces and their members, the admin pages, a table's grid with its fields, rows, count, search, filters, sorts and hidden fields, rows added, changed, expanded and deleted, fields and views added and deleted), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the default accounts and the test table. Use when writing or fixing a scenario for a Baserow site, choosing a step for a table, a workspace or an admin page, or turning a manual check of a role, a table or a row into a feature.
---

# baserow-scenarios

Scenarios for a site built with the Baserow plugin (`bash cmd-baserow-project.sh <site> --install --add-users`,
the open-source edition with the workspace Webship and the table Orders of its database Webship) in a container-based
workspace (DDEV by default), tested with webship-js and `@webship-js/baserow-steps` once
`bash cmd-tools-testing.sh <site>` set the project up. Every phrase below exists in the pack or in webship-js; a
scenario names no platform.

## Accounts

- `Given I am a logged in user with the "member" user`: `administrator` (the first account: staff, the admin of the
  workspace Webship), `member` (a member of Webship: its databases, tables, rows, fields and views) and `non_member`
  (an account in no workspace). `Given I am not logged in` for a visitor.
- The accounts are made through the site's own API (`cmd-tools-baserow-cli.sh <site> --add-users`); a suite never
  creates or deletes one, and never writes a password: it logs in by the handle. The sign-up form is tested through
  its refusals only.

## Phrases by area

| Area | Steps |
| --- | --- |
| Session | `I log in with the "member" user`, `I log in as "member@example.com" with the password "…"`, `the login should be refused with "The provided e-mail address or password is incorrect."`, `I should see the sign-in form`, `I should be logged in as "member"`, `I should not be logged in`, `I sign out` |
| Sign-up | `I go to the sign-up form`, `I sign up as "member@example.com" named "Someone" with the password "…"`, `the sign-up should be refused with "A user with the provided e-mail address already exists."` |
| Workspaces | `I go to the workspaces`, `the workspaces should include "Webship"` (`should not include`), `my role in the workspace "Webship" should be "Member"`, `the workspace "Webship" should list the database "Webship"` |
| Members | `I go to the members of the workspace "Webship"`, `the members should include "member@example.com" with the role "Member"`, `I should not be able to see the members of the workspace "Webship"` |
| Admin pages | `I go to the admin page "Users"`, `the admin page should show "member@example.com"`, `I should not be able to open the admin page "Users"` |
| Grid | `I open the table "Orders" of the database "Webship"`, `the grid should have the fields "Customer, Status, Total"`, `the grid should show 5 rows`, `the grid should count 5 rows`, `the grid should show a row with "Beta Foods"`, `the row with "Beta Foods" should show "Paid" in the field "Status"`, `the field "Total" should read "45, 80, 120, 150, 300"` |
| Search, filters, sorts | `I search the grid for "Gamma"`, `I filter the grid where "Customer" contains "Beta"`, `I filter the grid where "Total" is "higher than" "100"`, `I remove the filters of the grid`, `I sort the grid by "Total" ascending` (`descending`), `I remove the sorts of the grid`, `I hide the field "Total"` |
| Rows | `I add a row named "Webship test order"`, `I set the field "Total" of the row with "Webship test order" to "99"`, `I expand the row with "Beta Foods"`, `the expanded row should show "Paid" in the field "Status"`, `I fill in the field "Total" of the expanded row with "120"`, `I choose "Paid" in the field "Status" of the expanded row`, `I close the expanded row`, `I delete the row with "Webship test order"` |
| Fields and views | `I add the field "Webship test notes" of the kind "Single line text"`, `I delete the field "Webship test notes"`, `I create the "Grid" view "Webship test grid"`, `I switch to the view "Grid"`, `I should be on the view "Grid"`, `the views should include "Grid"`, `I delete the view "Webship test grid"` |

Text, links and fields elsewhere are webship-js's own: `I should see "…"`, `I go to "…"`, `I should be on "…"`.

## A scenario, start to end

A member adds an order, changes it and deletes it again:

```gherkin
Feature: The orders
  Scenario: A row is added, changed and deleted
    Given I am a logged in user with the "member" user
    When I open the table "Orders" of the database "Webship"
    And I add a row named "Webship test order"
    And I set the field "Total" of the row with "Webship test order" to "99"
    And I expand the row with "Webship test order"
    And I choose "Paid" in the field "Status" of the expanded row
    And I close the expanded row
    Then the row with "Webship test order" should show "Paid" in the field "Status"
    When I delete the row with "Webship test order"
    Then the grid should not show a row with "Webship test order"
```

## Traps found on a real site

- Until the page is hydrated, a form sends itself as a plain page load; the pack waits for the app's own flag first.
- A filter, a sort or a hidden field is saved on the view for every member at once: name what a scenario makes
  "Webship test ..." and let the pack's clean-up put the views back; run one suite at a time against a site.
- A select or a date field is changed in the expanded row, not typed in the grid.
- The members page opens for the workspace's admins only; the admin pages for staff accounts only ("Forbidden" for
  the others, with errors in the browser: tag such a scenario `@js-off`).
- The Kanban, Calendar and Timeline views, row comments and the extra workspace roles are paid features: never use
  them.

## Examples

- [`examples/session.feature`](examples/session.feature): the sign-in, its refusals, signing out, another account.
- [`examples/grid.feature`](examples/grid.feature): the grid, the search, filters, sorts and a hidden field.
- [`examples/rows.feature`](examples/rows.feature): the expanded row, a row added, changed and deleted.

Copy them into `tests/features/` of a project of a site built with `--install --add-users` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For Baserow.** Start with `ch10-authentication-authorization.md` (sign-ins, refusals and what each role
  may do), `ch07-waiting-dynamic-content.md` (waiting on the site's own signals, never on the clock) and
  `ch06-form-testing-recipes.md` (the fields and selects of a row).
