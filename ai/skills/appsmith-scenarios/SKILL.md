---
name: appsmith-scenarios
description: Write webship-js scenarios for an Appsmith site of the Webship Workspace from phrases that exist — the Appsmith step pack's steps by area (the sign-in and its refusals, the sign-up form's refusals, the admin settings, the workspaces and their apps, what each role may do, the members of a workspace, the editor with its widgets, properties, pages and deploy, and a deployed app with its fields, buttons, messages, texts, selects, table, dialogs and pages), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the default accounts and the test app. Use when writing or fixing a scenario for an Appsmith site, choosing a step for the editor or an app, or turning a manual check of a role, a page or an app into a feature.
---

# appsmith-scenarios

Scenarios for a site built with the Appsmith plugin (`bash cmd-appsmith-project.sh <site> --install --add-users`,
the Community Edition with the workspace Webship and its test app Webship Orders) in a container-based workspace
(DDEV by default), tested with webship-js and `@webship-js/appsmith-steps` once `bash cmd-tools-testing.sh <site>`
set the project up. Every phrase below exists in the pack or in webship-js; a scenario names no platform.

## Accounts

- `Given I am a logged in user with the "developer" user`: `administrator` (the instance's administrator, and an
  Administrator of Webship), `developer` (Developer of Webship: builds and deploys its apps) and `viewer` (App Viewer
  of Webship: uses its deployed apps). `Given I am not logged in` for a visitor.
- The accounts are made through the site's own sign-up form and API (`cmd-tools-appsmith-cli.sh <site> --add-users`);
  a suite never creates or deletes one, and never writes a password: it logs in by the handle. The sign-up form and an
  invitation are tested through their refusals only.

## Phrases by area

| Area | Steps |
| --- | --- |
| Session | `I log in with the "developer" user`, `I log in as an unknown account with the password "…"`, `I log in as "nobody@example.com" with the password "…"`, `the login should be refused with "incorrect/invalid credentials"`, `I should see the sign-in form`, `I should be logged in as "developer"`, `I should not be logged in`, `I sign out` |
| Sign-up | `I sign up as "developer@example.com" with the password "…"`, `the sign-up should be refused with "There is already an account registered with this email"`, `I type "not-an-email" and the password "short" into the sign-up form`, `the sign-up button should be disabled` (`enabled`) |
| Admin settings | `I open the admin settings`, `the admin settings should offer "General"`, `the admin settings should be refused` |
| Workspaces | `I go to the list of workspaces`, `I open the workspace "Webship"`, `the workspaces should include "Webship"` (`should not include`), `I create the workspace "Webship test space"`, `I rename the workspace "Webship test space" to "Webship test renamed"`, `I delete the workspace "Webship test renamed"` |
| Apps | `the workspace "Webship" should list the app "Webship Orders"` (`should not list`), `I should be able to edit the app "Webship Orders" in the workspace "Webship"` (`should not be able to`), `I should be able to create apps in the workspace "Webship"`, `I create the app "Webship test app" in the workspace "Webship"`, `I delete the app "Webship test app" from the workspace "Webship"`, `I search the apps for "Orders"`, `the search should offer the app "Webship Orders"`, `I launch the app "Webship Orders" from the workspace "Webship"`, `I edit the app "…" from the workspace "…"` |
| Members | `I open the members of the workspace "Webship"`, `the member "developer" should have the role "Developer"`, `I invite "not-an-email" to the workspace "Webship"`, `the invitation should be refused with "Invalid email address(es) found"` |
| Editor | `I add the "Input" widget to the page`, `I name the widget "NameInput"`, `I select the widget "NameInput"`, `I set the "Text" property to "Your name"`, `I set the "onClick" property to "{{showAlert('Hello ' + NameInput.text, 'success')}}"`, `the "Label" property should be "Greet me"`, `the page should have the widget "NameInput"` (`should not have`), `the page should show "Greet me"`, `I delete the widget "Text1"`, `I add a blank page to the app`, `the app should have the page "Page2"`, `I deploy the app` |
| A deployed app | `I am using the app "Webship Orders" of the workspace "Webship"`, `the app should be named "Webship Orders"`, `I fill in the app field "Customer name" with "…"`, `the app field "Customer name" should contain "…"`, `I press the app button "Say hello"`, `the app should show the success message "Hello Webship"`, `the app should show the text "Selected: Gamma Tools"` (`should not show`), `I choose "Shipped" in the app select "Status"`, `the app select "Status" should show "Shipped"` |
| Table, dialogs, pages | `I search the app table for "Beta"`, `the app table should show 1 row`, `the app table should show a row with "Beta Foods"`, `I select the app table row with "Gamma Tools"`, `the selected app table row should have "Gamma Tools"`, `I sort the app table by "total"`, `the app table column "total" should read "300, 150, 120, 80, 45"`, `the app should show the dialog "Order details"`, `I go to the app page "About"`, `the app page "About" should be open`, `I open the editor of this app`, `the site should deny the page` |

Text, links and fields of a page are webship-js's own: `I should see "…"`, `I go to "…"`, `I should be on "…"`.

## A scenario, start to end

A developer builds a form, wires a button to it, deploys the app and uses it:

```gherkin
Feature: Building and deploying
  Scenario: A developer builds a greeting form and deploys it
    Given I am a logged in user with the "developer" user
    When I create the app "Webship test greeting" in the workspace "Webship"
    And I add the "Input" widget to the page
    And I name the widget "NameInput"
    And I set the "Text" property to "Your name"
    And I add the "Button" widget to the page
    And I set the "Label" property to "Greet me"
    And I set the "onClick" property to "{{showAlert('Hello ' + NameInput.text, 'success')}}"
    When I deploy the app
    And I fill in the app field "Your name" with "Webship"
    And I press the app button "Greet me"
    Then the app should show the success message "Hello Webship"
```

## Traps found on a real site

- A card offers "Edit" and "Launch" only while the pointer is over it; an App Viewer's card offers "Launch" only, and
  an App Viewer who opens an editor by its address gets "Page not found". The pack's steps hover for you.
- The editor saves each change of a page by itself; a step that changes the page waits for that save. The label of a
  property is the one the property pane shows: an Input's label is its "Text", a Button's text its "Label".
- An event (onClick) offers a list of actions first; the step switches it to its code field ("JS") as a person does.
- The editor deploys an app in a new window; `I deploy the app` opens the deployed app in its own tab.
- A text of a deployed app shows its value a moment after the page draws, and a message (a toast) stays a few
  seconds: the pack waits for the value and notes every message the page shows.
- A field's label is not tied to its input, and a widget's box covers its button: use the pack's app steps, not
  webship-js's `I fill in` or `I press`, inside a deployed app.
- A table sorts descending on the first click of a header, ascending on the second.
- A sign-up makes a workspace of the new account's own: never complete one in a suite.
- A few refused sign-ins suspend the address for a day, even one the site does not have: refuse a new address each
  run (`I log in as an unknown account with the password "…"`).

## Examples

- [`examples/session.feature`](examples/session.feature): the sign-in, a refusal, the sign-up's refusals, the admin settings of each role.
- [`examples/workspaces-and-editor.feature`](examples/workspaces-and-editor.feature): the apps each role may edit, an app created and deleted, the members, a page built and deployed.
- [`examples/app.feature`](examples/app.feature): the test app's field and message, table, select, dialog and pages.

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
- **For Appsmith.** Start with `ch10-authentication-authorization.md` (sign-ins, refusals and what each role
  may do), `ch07-waiting-dynamic-content.md` (waiting on the site's own signals, never on the clock) and
  `ch06-form-testing-recipes.md` (the fields, selects and buttons of an app).
