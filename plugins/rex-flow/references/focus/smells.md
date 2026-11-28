# Focus: smells

Consistency with the project, and code smells. First read the project's CLAUDE.md / AGENTS.md and the docs they point to; cite them or existing code as the convention.

## Consistency

- Naming, file layout, imports, comments, error handling and logging match the surrounding code.

## Smells

- Dead code: unused functions, variables, imports, parameters.
- Duplicated logic that should be shared.
- Long functions, deep nesting, magic numbers or strings, mixed abstraction levels.
- God objects, shotgun surgery, feature envy, primitive obsession.

## Findings

Report only problems, one per line:

`SEVERITY file:line — problem — fix`

CRITICAL: crash, data loss, security hole or race. MAJOR: wrong behavior, missing error handling or broken contract. MINOR: style, doc drift, nits and optional improvements.

If there is nothing to report, reply exactly `NO ISSUES FOUND`.
