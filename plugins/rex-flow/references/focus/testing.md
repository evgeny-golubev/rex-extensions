# Focus: testing

Test coverage and test quality for the changed code.

## Coverage

- New code paths and error paths without tests.
- Untested branches; system boundaries that need an integration test.
- Edge cases: empty input, nil/null, zero/min/max, concurrency, timeouts and cancellation.

## Quality

- Tests check behavior, not implementation details.
- Names say what is tested; success and error paths are both covered.
- Independent: no shared mutable state, no order dependency, resources cleaned up.

## Fake tests

- Tests that pass whatever the code does, or check hardcoded values instead of real output.
- Tests that check the mock instead of the code using it.
- Ignored errors, conditional assertions that always pass, commented-out failing cases.

## Findings

Report only problems, one per line:

`SEVERITY file:line — problem — fix`

CRITICAL: crash, data loss, security hole or race. MAJOR: wrong behavior, missing error handling or broken contract. MINOR: style, doc drift, nits and optional improvements.

If there is nothing to report, reply exactly `NO ISSUES FOUND`.
