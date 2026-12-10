---
description: Test a Shopware shop of the Webship Workspace with webship-js and the shop step pack — set the testing stack up when it is missing, match every step, run the suite (or one feature, or one tag) in the shop's container, and report what passed and why anything failed.
argument-hint: '<shop> [tests/features/<name>.feature | @tag]'
---

# /shopware-test

Test the Shopware shop named in: `$ARGUMENTS`

`$ARGUMENTS` stands for what was typed after the command. An AI CLI that does not fill it in reads the same from the
request: the name of the shop, then, if anything, one feature path or one tag.

The first word is the shop (its folder name in a sites folder of the workspace). What follows, if anything, narrows
the run: a path that starts with `tests/features/` is one feature (or one folder of features), a word that starts
with `@` is a tag expression. With nothing after the shop, the whole suite runs. With no shop at all, stop and ask for
one: list the candidates with `ls -d ~/workspace/*/*/.ddev/config.shopware.yaml`.

The workspace is container-based (DDEV by default) and everything below runs in the project's containers through the
workspace's own command. Never run `npx cucumber-js`, `npx playwright` or `node` on the host for a shop.

## 1. Find the shop

```bash
ls -d ~/workspace/*/<shop>/.ddev/config.shopware.yaml
```

Work from that sites folder (`cd ~/workspace/<folder>`). A shop built without `--install --add-users --demo-data` has
no default accounts and no demo catalogue to test: say so, and name the command
(`bash cmd-shopware-project.sh <shop> --install --add-users --demo-data`, or `bash cmd-tools-add-users.sh <shop>
shopware` for the accounts alone).

## 2. Set the testing stack up, when it is missing

```bash
ls <shop>/cucumber.js || bash cmd-tools-testing.sh <shop>
```

The setup adds the step pack, the users registry (`administrator`, `editor`, `customer`), the managing account, and a
first feature, `tests/features/site.feature`.

## 3. Match every step, then run

```bash
bash cmd-tools-shopware-console.sh <shop> --counts                          # what the shop holds before the run
bash cmd-tools-testing.sh <shop> --dry-run                                  # every step matched, nothing run
bash cmd-tools-testing.sh <shop> --run                                      # the whole suite
bash cmd-tools-testing.sh <shop> --run --path tests/features/site.feature   # one feature
bash cmd-tools-testing.sh <shop> --run --tags @critical                     # one tag
bash cmd-tools-shopware-console.sh <shop> --counts                          # and after: the same
```

## 4. Report

The scenarios and steps that passed and failed, then for each failure: the step, its message and hint, the
screenshot the run kept, and what it means (a defect of the shop, or a scenario to fix). A run that was stopped half
way can leave an order, a guest customer, or a product or promotion named "Test …": compare the counts, name what is
left, and remove it with `bash cmd-tools-shopware-console.sh <shop> --tidy`. A suite never creates an account, never
writes a password into a feature file, and never writes a platform name into a step phrase. For writing or fixing
scenarios, use the `shopware-scenarios` skill or hand over to the `shopware-tester` agent; for changing the shop, to
`shopware-site-builder`.

Before you write or change a scenario, or read a failed run, read the book *Automated Functional Testing Recipes* (its
`README.md`, then the matching chapter): `.claude/automated-functional-testing-recipes/` in the project,
`~/.claude/automated-functional-testing-recipes/`, or
https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
