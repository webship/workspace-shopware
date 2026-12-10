Feature: The Shopware plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the Shopware builder, each AI folder lists the
  items of its kind the plugin ships, and Settings lists the plugin with its own page.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "Shopware"
     When I go to "/settings/plugin/shopware"
     Then I should see "@webship.co/workspace-shopware"
      And I should see "cmd-shopware-project.sh"
      And I should see "shopware-site-builder"

  Scenario: A sites folder offers the Shopware builder
    Given I am on "/dev"
     Then "option[value='cmd-shopware-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=shopware-"
     Then I should see "shopware-site-builder"
      And I should see "shopware-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=shopware-scenarios"
     Then I should see "shopware-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=shopware-test"
     Then I should see "shopware-test"

  Scenario: The AI Prompts folder lists the prompt the plugin ships
    Given I am on "/ai-prompts?q=shopware-"
     Then I should see "shopware-build-and-test"
