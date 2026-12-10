---
name: shopware-scenarios
description: Write webship-js scenarios for a Shopware shop (the open-source e-commerce platform, its Community Edition) of the Webship Workspace from phrases that exist — the shop step pack's steps by area (signing in to the storefront and to the administration and the refusals, the listing with its filters and sorting, search and its suggestions, a product and its variants, the cart and a promotion code, a guest's checkout, the payment and shipping methods, the order and its mail, the customer account, the administration's lists, a product and a promotion made through their forms, an order's status, what a role may open), the demo catalogue they read, and the traps found on a real shop. Use when writing or fixing a Shopware scenario.
---

# shopware-scenarios

Scenarios for a shop built with the Shopware plugin (`bash cmd-shopware-project.sh <shop> --install --add-users
--demo-data`) in a container-based workspace (DDEV by default), tested with webship-js and `@webship-js/shopware-steps`
once `bash cmd-tools-testing.sh <shop>` set the project up. Every phrase below exists in the pack or in webship-js; a
scenario names no platform.

## Accounts

- `Given I am a logged in user with the "customer" user`: the customer `customer@example.com`, in the storefront.
- `Given I am a logged in user with the "administrator" user`: an administrator of the administration.
- `Given I am a logged in user with the "editor" user`: the role "Catalogue editor", the products only.
- `Given I am not logged in`: a visitor of both areas.
- The accounts are made by the build (`cmd-tools-add-users.sh <shop> shopware`); a suite never creates or deletes one,
  and never writes a password: it signs in by the handle.

## Phrases by area

| Area | Steps |
| --- | --- |
| Session | `I log in with the "editor" user`, `I sign in to the shop as "…" with the password "…"`, `I log in to the administration as "…" with the password "…"`, `I should be signed in to the shop as "customer"` (`should not be signed in to the shop`), `I should be logged in to the administration as "editor"` (`should not be …`), `I sign out of the shop`, `I log out of the administration`, `the shop should refuse the sign-in with "…"`, `the administration should refuse the login with "…"` |
| Sign-up, cookies | `I try to register with the email address of the "customer" user`, `I send the registration form empty`, `the field "Email address" should show the error "…"`, `I accept only the technically required cookies`, `I should see the cookie banner` |
| Listing | `I open the category "Clothing" from the main navigation`, `the listing should show 3 products`, `the listing should show the product "…"` (`should not show`), `the listing should show the products in this order:`, `I filter the listing by "Blue" of "Colour"`, `I filter the listing by a price from "19" to "19.99"`, `I show only the products with free shipping`, `the active filters should be "Blue"`, `there should be no active filters`, `I remove the active filter "Blue"`, `I reset all filters`, `I sort the listing by "Price descending"` |
| Search | `I type "properties" in the search box`, `the search suggestions should include "…"` (`should not include`), `I search the shop for "variant"`, `the search should find 1 product` |
| Product | `I open the product "Variant product"`, `I should be on the product page of "…"`, `I choose "Red" as the "Colour"`, `the chosen "Colour" should be "Red"`, `the product number should be "…"`, `the product price should be "€19.99"`, `the path "/no-such-page" should show the page not found page` |
| Cart | `the cart is empty`, `I add 2 of the product to the cart`, `I add "Main product" to the cart from the listing`, `the cart panel should be open`, `I continue shopping`, `I open the cart page`, `the cart should contain 2 of "…"` (`the promotion "…"`, `should not contain`), `I change the quantity of "…" in the cart to 3`, `I remove "…" from the cart`, `I apply the promotion code "…"`, `the cart should say "…"`, `the cart total should be "€991.90"`, `I go to the checkout` |
| Checkout, account | `I check out as a guest with the email address "guest@example.org"`, `I continue the checkout without my details`, `I choose the payment method "Paid in advance"` (`shipping method`), `the chosen payment method should be "…"`, `I accept the terms and conditions`, `I submit the order`, `the order should be placed`, `the order should not be placed until the terms are accepted`, `the placed order should be paid with "…"` (`shipped with`), `the order confirmation email should be sent to "…"`, `I open "Orders" in my account`, `my orders should list the placed order`, `my default billing address should contain "…"` |
| Administration | `the dashboard should greet "Ada"`, `the administration menu should offer "Products"` (`should not offer`), `I open the "Orders" list of the administration`, `I search the administration list for "…"`, `the administration list should show "…"` (`should not show`, `should count 6 items`), `I open "…" from the administration list`, `I delete "…" from the administration list`, `I create the product "Test desk lamp" priced "19.99" with 10 in stock`, `I save a new product without a name`, `the administration should notify "…"`, `the administration field "Name" should show the error "…"`, `I create the promotion "Test ten off" with the code "TESTTEN" for 10 percent off`, `I open the placed order in the administration`, `I change the order status to "In Progress"`, `the order status should be "…"`, `the customer detail "Customer number" should be "WS-10001"`, `I go to the administration page "/sw/order/index"`, `the administration should deny access` |

## The demo catalogue

`--demo-data` adds the free demo catalogue `swag/demo-data` 2.1.0 (MIT): the categories "Clothing" (with "Women" and
"Men") and "Free time & electronics"; the products "Main product" (€495.95), "Variant product" (Colour Blue, Red,
White × Size M, XL; €19.99), "Main product with properties", "Main product, free shipping with highlighting" (€20.00),
"Main product with reviews" and "Main product with advanced prices" (€750.00); the payment methods Cash on delivery,
Paid in advance and Invoice; the shipping methods Standard and Express. A suite reads it and never changes it.

## Traps found on a real shop

- The search suggests loosely: "main prod" also suggests "Variant product". Pick words only the product you mean has.
- A listing's products with the same price keep no fixed order: sort by price only among products of different prices.
- A product with variants has no "Add to shopping cart" in a listing: add it from its own page.
- The order confirmation mail is sent by the worker of the message queue: no worker, no mail.
- The administration's product form works out the net price with the shop: a save before that is refused.
- Opening an order in the administration makes a draft of it; the pack deletes the draft with the order.
- A list of the administration is filtered by typing in its search bar; Enter there opens the bar's "Frequently
  used" entry instead, so the step never presses it.
- A wrong administration password answers 400 and a missing page 404, which the browser logs: such scenarios carry
  `@js-off`.

## Whole features

`examples/` holds three features that pass on a shop built with `--install --add-users --demo-data`: signing in and
out (`session.feature`), the cart (`cart.feature`) and the checkout (`checkout.feature`).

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
- **For a shop.** Start with `ch10-authentication-authorization.md` (logins, refusals and what each role may do),
  `ch07-waiting-dynamic-content.md` (waiting on the shop's own signals) and `ch17-custom-step-definitions.md` (domain
  steps in the language of the shop).
