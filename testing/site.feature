Feature: The notes app answers, its accounts sign in, and a note is kept the way it was meant
  As the owner of the notes app
  I want the sign-in, the default accounts, a note of my own and what another account may read to work
  So that the people who use it can rely on it

  # The default accounts of the Workspace's builder (cmd-tools-memos-cli.sh --add-users) with their made-up notes:
  # administrator (the first account, an Admin), user and user2 (Users). A scenario never creates or deletes an
  # account; what it writes starts with "Webship test" and is removed at its end.

  Scenario: The first administrator is set up, and a visitor is asked to sign in
    Given I am not logged in
    Then the first administrator should be set up
    And I should not be logged in

  Scenario: An account signs in through the form and out again
    Given I am not logged in
    When I log in with the "user" user
    Then I should be logged in as "user"
    When I log out
    Then I should not be logged in

  Scenario: A note with a tag, pinned, kept for the signed-in users
    Given I am a logged in user with the "user" user
    And I go to the timeline
    When I post the note "Webship test site note #site" for "Signed-in users"
    And I pin the note "Webship test site note"
    Then the note "Webship test site note" should be pinned
    And the note "Webship test site note" should show the tag "#site"
    And the note "Webship test site note" should be visible to "Signed-in users"

  Scenario: Another account reads what is shared with signed-in users, not what is private
    Given I am a logged in user with the "user2" user
    When I go to the notes of "user"
    Then I should see the note "Weekly plan"
    And I should not see the note "Gift ideas"

  Scenario: The administrator sees the members
    Given I am a logged in user with the "administrator" user
    When I go to the settings section "Member"
    Then the member "user" should be listed as "User" and "Active"
