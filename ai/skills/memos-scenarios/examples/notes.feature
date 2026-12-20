Feature: Notes kept in order
  As a signed-in person
  I want to write a note with tags and markdown, pin it, archive it and delete it
  So that my timeline holds what matters

  Background:
    Given I am a logged in user with the "user" user
    And I go to the timeline

  Scenario: A note in markdown with a task
    When I write the note:
      """
      Webship test agenda #notes
      ## Monday
      Some **important** words
      - [ ] call home
      """
    And I save the note
    Then the note "Webship test agenda" should show "Monday" as a heading
    And the note "Webship test agenda" should show "important" as bold
    And the note "Webship test agenda" should show the tag "#notes"
    When I tick the task "call home" of the note "Webship test agenda"
    Then the task "call home" of the note "Webship test agenda" should be done

  Scenario: Pin, archive, restore and delete
    When I post the note "Webship test keep in order"
    And I pin the note "Webship test keep in order"
    Then the note "Webship test keep in order" should be pinned
    When I archive the note "Webship test keep in order"
    Then the note "Webship test keep in order" should be in the archive
    When I restore the note "Webship test keep in order"
    And I go to the timeline
    And I delete the note "Webship test keep in order"
    Then I should not see the note "Webship test keep in order"
