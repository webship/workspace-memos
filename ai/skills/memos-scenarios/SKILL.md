---
name: memos-scenarios
description: Write webship-js scenarios for a Memos app (the self-hosted notes app) in the Webship Workspace from phrases that exist — the Memos step pack's steps by area (signing in and its refusals, sign-up and the first administrator, writing a note with tags and markdown and choosing who reads it, the timeline and the archive with edit, pin, archive, restore, delete and tasks, the search and the tag filter, another account's notes and the public ones, comments, reactions and attachments, the account's settings, the members and the instance's switches), the handles of the users registry, the traps found on a real app, and three features that pass on an app built with the default accounts. Use when writing or fixing a scenario for a Memos app, choosing a step for a note, a list or a setting, or turning a manual check into a feature.
---

# memos-scenarios

Scenarios for an app built with the Memos plugin (`bash cmd-memos-project.sh <site> --install
--add-users`, the release binary with the accounts and their made-up notes) in a container-based workspace (DDEV by
default), tested with webship-js and `@webship-js/memos-steps` once `bash cmd-tools-testing.sh <site>` set the
project up. Every phrase below exists in the pack or in webship-js; a scenario names no platform, and says "note" for
what the app calls a memo.

## The accounts

Sign in by a handle of the users registry in `cucumber.js`: `administrator` (the first account, an Admin: the
members and the instance's settings), `user` and `user2` (Users: two, so a scenario shows what one may read of the
other's notes). Never write a password; never create or delete an account in a suite.

The made-up notes of the build: administrator's "Welcome to the team notes #announcement" (Everyone, pinned) and
"Server checklist #ops" (Only me); user's "Weekly plan #work" (Signed-in users), "Reading list #books" (Everyone) and
"Gift ideas #personal" (Only me); user2's "Team lunch on Friday #team" (Signed-in users).

## The session, sign-up and the first administrator

```gherkin
Given I am a logged in user with the "user" user
Given I am not logged in
When I log in with the "user2" user
When I log in as "user" with the password "not-the-right-one"
Then I should be logged in as "user"
Then I should not be logged in
When I log out
Then the login should be refused with "Incorrect username or password"
When I try to sign up as "user" with the password "a-new-password-1"
Then the sign-up should be refused with "username is already in use"
Then the sign-up page should be open
Then the first administrator should be set up
```

## Writing a note

```gherkin
When I write the note "Webship test shopping #groceries"
When I write the note:
  """
  Webship test markdown #notes
  ## Agenda
  Some **important** words
  - [ ] buy milk
  """
When I set the visibility of the note to "Signed-in users"
When I save the note
When I post the note "Webship test hello #team" for "Everyone"
Then a new note should start as "Only me"
Then an empty note should not be saved
```

## The timeline and the archive

```gherkin
When I go to the timeline
When I go to the archive
Then I should see the note "Weekly plan"
Then I should not see the note "Gift ideas"
Then I should see 3 notes
Then the note "Weekly plan" should show the tag "#work"
Then the note "Webship test markdown" should show "Agenda" as a heading
Then the note "Reading list" should be visible to "Everyone"
When I edit the note "Webship test draft" to read "Webship test final"
When I change the visibility of the note "Webship test hello" to "Only me"
When I pin the note "Webship test hello"
Then the note "Webship test hello" should be pinned
Then the note "Webship test hello" should be the first note
When I archive the note "Webship test hello"
Then the note "Webship test hello" should be in the archive
When I restore the note "Webship test hello"
When I delete the note "Webship test hello"
When I tick the task "buy milk" of the note "Webship test markdown"
Then the task "buy milk" of the note "Webship test markdown" should be done
```

## Finding notes

```gherkin
When I search the notes for "plan"
When I filter the notes by the tag "#books"
Then the notes should be filtered by "books"
When I clear the note filters
Then the tag "#books" should be listed with 1 note
When I go to the notes of "user"
When I go to the public notes
```

## Comments, reactions and attachments

```gherkin
When I open the note "Weekly plan"
When I comment "Webship test agreed" on the note "Weekly plan"
Then the note "Weekly plan" should have the comment "Webship test agreed"
Then the note "Weekly plan" should have 1 comment
When I react with "thumbs up" to the note "Weekly plan"
Then the note "Weekly plan" should have the reaction "thumbs up" from "user2"
When I take back my reaction "thumbs up" to the note "Weekly plan"
When I attach the file "tests/fixtures/webship-test-note.txt" to the note
Then the note "Webship test with a file" should have the attachment "webship-test-note.txt"
When I go to the attachments
Then the attachments should list "webship-test-note.txt"
```

## Settings

```gherkin
When I go to the settings section "Preferences"
Then the settings should not offer the section "Member"
When I change my nickname to "Webship test nickname"
Then my nickname should be "Webship test nickname"
When I try to change my password to "new-password-1" and "new-password-2"
Then the password change should be refused with "match"
When I set the default visibility of my notes to "Everyone"
Then the member "user" should be listed as "User" and "Active"
When I try to add the member "user" with the password "a-new-password-1"
Then the new member should be refused with "username is already in use"
When I turn on "Allow public access" in the system settings
Then "Allow public access" should be on in the system settings
```

## Traps found on a real app

- The timeline shows the account's own notes only; another account's notes are at "the notes of" that account, with
  what the session may read: "Signed-in users" and "Everyone", never "Only me".
- A visitor sees public notes only when the administrator turned on "Allow public access" (the pack puts it back).
- The composer shapes markdown as a person types it; `When I write the note:` types plain text in its "Markdown
  mode" (an account setting, put back afterwards).
- A note's "Add reaction" shows only on hover; the step hovers first. A note for "Only me" has no visibility badge.
- A new account with no notes is greeted by a welcome guide; the sign-in step closes it.
- What a scenario writes must start with "Webship test": the steps refuse another text, and the pack removes those
  notes, comments and the scenario's reactions at its end.
- A scenario about a refusal (a wrong password, a taken username) carries `@js-off`: the browser logs the refusal.

## Examples

- [`examples/session.feature`](examples/session.feature): signing in and out, a wrong password, a taken username at sign-up.
- [`examples/notes.feature`](examples/notes.feature): a note with tags and markdown, pinned, archived, restored and deleted.
- [`examples/sharing.feature`](examples/sharing.feature): what another account reads, a comment and a reaction.

Copy them into `tests/features/` of a project of an app built with `--install --add-users` and run them:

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
- **For Memos.** Start with `ch07-waiting-dynamic-content.md` (waiting on the app's own signals, never on the clock),
  `ch10-authentication-authorization.md` (sign-in, refusals and what each account may read) and
  `ch06-form-testing-recipes.md` (the fields, messages and buttons of a form).
