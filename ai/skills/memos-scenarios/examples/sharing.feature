Feature: What another account reads, and its answers
  As a signed-in person
  I want to read what others share with me, answer it and react to it
  So that a note can be talked about

  Scenario: What is shared with signed-in users, not what is private
    Given I am a logged in user with the "user2" user
    When I go to the notes of "user"
    Then I should see the note "Weekly plan"
    And I should not see the note "Gift ideas"

  Scenario: A comment and a reaction on another account's note
    Given I am a logged in user with the "user2" user
    When I go to the notes of "user"
    And I react with "thumbs up" to the note "Weekly plan"
    Then the note "Weekly plan" should have the reaction "thumbs up" from "user2"
    When I comment "Webship test see you there" on the note "Weekly plan"
    Then the note "Weekly plan" should have the comment "Webship test see you there"
