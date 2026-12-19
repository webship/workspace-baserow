Feature: The Baserow plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the Baserow builder, each
  AI folder lists the items of its kind the plugin ships, and the Plugins page lists the plugin
  with its steps.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "Baserow"
     When I go to "/settings/plugin/baserow"
     Then I should see "@webship.co/workspace-baserow"
      And I should see "cmd-baserow-project.sh"
      And I should see "baserow-site-builder"

  Scenario: A sites folder offers the Baserow builder
    Given I am on "/dev"
     Then "option[value='cmd-baserow-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=baserow-"
     Then I should see "baserow-site-builder"
      And I should see "baserow-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=baserow-scenarios"
     Then I should see "baserow-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=baserow-test"
     Then I should see "baserow-test"

  Scenario: The AI Prompts folder lists the prompts the plugin ships
    Given I am on "/ai-prompts?q=baserow-"
     Then I should see "baserow-build-and-test"
      And I should see "baserow-scenarios-for-an-area"
