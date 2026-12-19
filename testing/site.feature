Feature: The site answers, its accounts sign in, and the test table works
  As the owner of the site
  I want the sign-in, each default account and the test table to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-baserow-cli.sh --add-users); a scenario logs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on a site built with --install
  # --add-users (the workspace Webship, its database Webship and the table Orders with five rows).

  @critical
  Scenario: The sign-in form answers
    Given I am not logged in
    When I go to "/login"
    Then I should see the sign-in form

  Scenario: A member signs in through the form and out again
    Given I am not logged in
    When I log in with the "member" user
    Then I should be logged in as "member"
    When I sign out
    Then I should not be logged in

  Scenario Outline: Each default account signs in
    Given I am a logged in user with the "<user>" user
    Then I should be logged in as "<user>"

    Examples:
      | user          |
      | administrator |
      | member        |
      | non_member    |

  Scenario: A member is in the workspace, an account in no workspace is not
    Given I am a logged in user with the "member" user
    When I go to the workspaces
    Then my role in the workspace "Webship" should be "Member"
    Given I am a logged in user with the "non_member" user
    When I go to the workspaces
    Then the workspaces should not include "Webship"

  Scenario: A wrong password is refused
    When I log in as "member@example.com" with the password "not-the-right-one"
    Then the login should be refused with "The provided e-mail address or password is incorrect."
    And I should not be logged in

  Scenario: A member reads the orders
    Given I am a logged in user with the "member" user
    When I open the table "Orders" of the database "Webship"
    Then the grid should show 5 rows
    And the row with "Beta Foods" should show "Paid" in the field "Status"
    When I search the grid for "Gamma"
    Then the grid should show 1 row
