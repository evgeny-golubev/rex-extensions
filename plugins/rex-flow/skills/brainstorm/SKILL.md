---
name: brainstorm
description: Turns an idea into a validated design through one-question-at-a-time dialogue, 2-3 approaches with a recommendation, and a design confirmed section by section. Use before creative work or significant changes, or when the user says "brainstorm", "let's brainstorm", "think through", "help me design", "explore options for", or asks for deep analysis of a feature or architectural decision.
argument-hint: <idea or problem>
allowed-tools: Read, Write, Glob, Grep, Bash, Agent, Skill, AskUserQuestion, EnterPlanMode
---

# Brainstorm

Turn an idea into a design before any code is written.

## 1. Understand the idea

- Check the context first: relevant files, docs, recent commits.
- Ask one question per message, multiple choice when you can (AskUserQuestion). Split big topics into several questions.
- Cover purpose, constraints, success criteria and where it plugs into the code.

## 2. Approaches

Propose 2–3 approaches, recommended one first: how it works, pros, cons, and why you'd pick it. Keep it conversational.

Optional second opinion: offer the user a short external view on the options. If they want it:
1. Pick `<topic>`: a short kebab-case slug of `a-z`, `0-9` and `-` only. Write a prompt file with the Write tool to `/tmp/rex-flow-brainstorm-<topic>.md`: the problem, the approaches as written, and the relevant file paths; ask for a brief read-only opinion where every concern is one line `MINOR|MAJOR <option or file> — concern — suggestion`, or exactly `NO ISSUES FOUND`.
2. Run with Bash, `run_in_background: true`:
   `"${CLAUDE_PLUGIN_ROOT}/scripts/review-with.sh" '${user_config.reviewer}' '${user_config.use_hub}' /tmp/rex-flow-brainstorm-<topic>.md`
   Keep the single quotes. If a value still reads `${user_config.…}`, use `agy` and `auto`.
3. Show its concerns next to your own view. On a non-zero exit, say "External review didn't run: <reason from stderr>" and go on.
4. Delete the prompt file.

Let the user pick the approach.

## 3. Design

- Present the design in sections of 200–300 words and ask after each one whether it looks right.
- Cover architecture, components, data flow, error handling and testing.
- Go back when something doesn't fit.
- YAGNI: cut every feature the goal doesn't need.
- When code would repeat, ask the user: duplication (simpler, no coupling) or abstraction (DRY, more complexity)? Explain the trade-off first.

## 4. Next step

Ask with AskUserQuestion:
- **Write plan**: invoke `/rex-flow:plan` and pass the agreed design, the files found and every decision made, so nothing is asked again.
- **Plan mode**: enter plan mode with EnterPlanMode.
- **Start now**: implement directly when the design is small.
