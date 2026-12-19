Build a Baserow site with its default accounts and its test table in a sites folder and prove it with its first webship-js feature.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Build the Baserow site named <name> at the release <3.0.2|X.Y.Z> with its default accounts and its test table in this sites folder and test it with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a site somebody still needs
# the official all-in-one image is about 2 GB on disk the first time; the site takes about 1.5 GB of memory (capped at 2 GB): check free -g and df -h / first, start it only with its peak plus 2 GB free, build one site at a time
# nothing on the host: the site and its database run in its container; only the free open-source edition, no licence key, no premium or enterprise feature, no account anywhere
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-baserow-project.sh <name> --baserow-version <3.0.2|X.Y.Z> --install --add-users
   (the official image as a service of the project, the first account, the accounts member and non_member, the workspace Webship and the table Orders)
2. bash cmd-tools-baserow-cli.sh <name>
   tell me the release, the address and the accounts it lists
3. bash cmd-tools-testing.sh <name>
   webship-js, the step pack, the users registry and tests/features/site.feature
4. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/site.feature
5. bash cmd-tools-testing.sh <name> --run --path tests/features/site.feature

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the release, how many scenarios and steps passed.
Then ask me whether to keep the site or remove it with: bash cmd-tools-remove.sh <name>
"""
```
