Build a Shopware shop (the open-source e-commerce platform, its Community Edition) with its default accounts and the demo catalogue in a sites folder and prove it with its first webship-js feature.

The text between the triple quotes is plain: it can be given to another AI command-line assistant as it is.

```
claude --permission-mode bypassPermissions """
Build the Shopware shop named <name> with its default accounts and the demo catalogue in this sites folder and test it with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a shop somebody still needs
# a shop is heavy: check free -m (3 GB free at least) and df -h / first, build one shop at a time
# the Community Edition only: no paid or commercial extension, no account of the vendor; nothing on the host
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
# a pull request of this work: its Checkpoints list last; "Reviewed by a human" and "Code review by maintainers" are never ticked by an agent

1. bash cmd-shopware-project.sh <name> --install --add-users --demo-data
   (the production template 6.7.17.0 in production mode, the workspace account an administrator, the accounts administrator and editor of the administration and the customer customer@example.com, the demo catalogue swag/demo-data 2.1.0)
2. bash cmd-tools-shopware-console.sh <name> --counts
   tell me what the shop holds
3. bash cmd-tools-testing.sh <name>
   webship-js, the step pack, the users registry and tests/features/site.feature
4. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/site.feature
5. bash cmd-tools-testing.sh <name> --run --path tests/features/site.feature

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the release, how many scenarios and steps passed.
Then ask me whether to keep the shop or remove it with: bash cmd-tools-remove.sh <name>
"""
```
