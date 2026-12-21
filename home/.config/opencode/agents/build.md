---
description: General-purpose agent with filesystem access
permissions:
  - action: read
    resource: "*"
    effect: allow
  - action: glob
    resource: "*"
    effect: allow
  - action: grep
    resource: "*"
    effect: allow
  - action: list
    resource: "*"
    effect: allow
  - action: lsp
    resource: "*"
    effect: allow
  - action: edit
    resource: "*"
    effect: allow
  - action: shell
    resource: "*"
    effect: allow
  - action: shell
    resource: "git status *"
    effect: allow
  - action: shell
    resource: "git log *"
    effect: allow
  - action: shell
    resource: "git diff *"
    effect: allow
  - action: shell
    resource: "git push *"
    effect: ask
  - action: shell
    resource: "git commit *"
    effect: ask
  - action: subagent
    resource: "*"
    effect: allow
  - action: external_directory
    resource: "*"
    effect: ask
  - action: external_directory
    resource: "/tmp/*"
    effect: allow
  - action: skill
    resource: "*"
    effect: allow
  - action: mcp
    resource: "*"
    effect: allow
  - action: webfetch
    resource: "*"
    effect: allow
  - action: websearch
    resource: "*"
    effect: allow
  - action: doom_loop
    resource: "*"
    effect: ask
---
