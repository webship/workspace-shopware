@site
Feature: The shop answers and its accounts work
  A first feature of a shop of the Webship Workspace, placed by the testing setup: the storefront lists the demo
  catalogue, the customer signs in to the storefront, and a member of staff to the administration. It passes on a shop
  built with --install --add-users --demo-data; add your own features beside it.

  # The accounts are the default ones (cmd-tools-add-users.sh <project> shopware); a scenario signs in by a handle of
  # the users registry in cucumber.js, so no password is written here.

  @critical
  Scenario: A category lists its products
    Given I am not logged in
    And I accept only the technically required cookies
    When I open the category "Clothing" from the main navigation
    Then the listing should show the product "Variant product"

  @critical
  Scenario: The customer signs in to the storefront
    Given I am a logged in user with the "customer" user
    Then I should be signed in to the shop as "customer"

  Scenario: A catalogue editor sees the products and not the orders
    Given I am a logged in user with the "editor" user
    Then the administration menu should offer "Products"
    And the administration menu should not offer "Orders"
