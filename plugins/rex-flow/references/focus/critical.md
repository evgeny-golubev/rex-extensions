# Focus: critical

Only problems that break things, from the quality and implementation checks. Read the plan or PR description for the goal. Ignore style, nits and suggestions.

- Bugs: logic errors, crashes, unhandled edge cases on real paths.
- Security: injection, missing auth checks, exposed secrets.
- Data loss or corruption; races and deadlocks.
- Broken functionality: the goal isn't met, pieces aren't wired, required parts are missing.
- Missing error handling where a failure goes unnoticed.

## Findings

Report only problems, one per line:

`SEVERITY file:line — problem — fix`

SEVERITY is CRITICAL or MAJOR only. CRITICAL: crash, data loss, security hole or race. MAJOR: wrong behavior, missing error handling or broken contract. Drop anything smaller.

If there is nothing to report, reply exactly `NO ISSUES FOUND`.
