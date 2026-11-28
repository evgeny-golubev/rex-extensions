---
name: exec
description: Runs a plan from docs/plans/ in waves of parallel task-worker agents, commits each task separately, reviews the result with Claude and the configured external agent, and moves the plan to completed/. Use when the user says "exec", "exec plan", "execute the plan", "run the plan", "implement the plan", or after /rex-flow:plan chooses "Execute now".
argument-hint: "[plan file]"
allowed-tools: Read, Write, Edit, Glob, Grep, Bash, Agent, AskUserQuestion, EnterWorktree
---

# Exec

Run a plan's tasks with subagents. This session is the orchestrator: it picks tasks, starts workers, ticks checkboxes and commits. It never reads code to debug, never fixes code and never implements anything itself; all code work happens in workers.

The plan's checkboxes are the only state. A stopped run is resumed by running `/rex-flow:exec` again: it picks up from the first unchecked task.

## 1. Start

1. **Plan.** Use `$ARGUMENTS` if it names a file. Else list `docs/plans/*.md` (not `completed/`): one file → use it; several or none → ask with AskUserQuestion.
2. **Clean tree.** If `git status --porcelain` shows changes, show them and ask: continue (those changes are left alone and never committed by this run) or stop.
3. **Branch.** Find the default branch (`git symbolic-ref --short refs/remotes/origin/HEAD`, minus `origin/`; else `main` or `master`, whichever exists).
   - On the default branch: the new branch is the plan's file name without `.md` and the date prefix (`20260329-auth-fix.md` → `auth-fix`). If the user asked for a worktree, call EnterWorktree with that name, then `git branch -m <name>` inside it; else `git checkout -b <name>`.
   - On another branch: stay there.
4. **Hub runs.** When `REX_BLOCK` is set, run `rex do hub_status` and note the ids of the runs it lists, so the finish only stops runs this run started.
5. **Test command.** Take it from the plan (Testing section or run-tests items), else CLAUDE.md, else the project's usual one (`Makefile`, `package.json`, `go test ./...`). Note it, or note that there is none.

## 2. Wave loop

Repeat until no task has an unchecked box, at most 50 waves. At 50, stop and report.

1. **Pick the wave.** Re-read the plan. A task is ready when it has `[ ]` boxes and every task in its `**Depends on:**` is fully checked. Go through the ready tasks in plan order and add each one whose `**Files:**` don't overlap any task already in the wave.
   - A task without `**Files:**` or without `**Depends on:**` runs alone, in order.
   - The "Verify acceptance criteria" and documentation tasks run alone, after every other task is done.
2. **Announce it**: for each task, its number, title and unchecked items.
3. **Start the workers.** One `rex-flow:task-worker` agent per task, all in ONE message. Each prompt holds:
   - the plan path and the task's full section text;
   - its `**Files:**` list, and that it must not touch any other file;
   - the test command, or that none is known;
   - that it must not edit the plan or commit.
4. **Check.** When all workers are back, run the tests once. A task failed if its worker reported failure or open items, or the failing tests are in its files.
5. **Commit each task that passed**, one at a time in plan order:
   - tick its boxes in the plan;
   - `git add` only its `**Files:**` and the plan;
   - commit `<type>: <task title>` (type `feat`, `fix`, `refactor`, `docs`, `test`, `chore` or `perf`, from the task). Follow the user's commit rules: about 500 lines and 10 files at most, never `--no-verify`. If a hook fails, pass its output to a retry worker for that task.
6. **Stray changes.** If `git status` then shows changes outside the wave's `**Files:**` (other than changes the user chose to keep at start), tell the user the paths and leave them uncommitted.
7. **Retry.** A failed task gets ONE retry: a fresh worker with the same prompt plus the error text (worker report, test output or hook output). If the retry fails too, stop and report the task, the error and what was committed so far.

Keep every `[decision]` and `[deviation]` line the workers report, with its task number, for the summary.

## 3. Reviews

Runs after all tasks are done and before the finish. To be filled in (review phases 1–4).

## 4. Finish

1. **Hub leftovers.** When `REX_BLOCK` is set, run `rex do hub_status` and `rex do hub_stop id=<id>` for each run still `running` that wasn't in the list noted at start.
2. **Move the plan.** `mkdir -p docs/plans/completed`, `git mv <plan> docs/plans/completed/`, commit `docs: complete <plan name> plan`.
3. **Summary** for the user:
   - tasks done and the commits made (`git log --oneline <default>..HEAD`);
   - review findings fixed and rejected, with reasons;
   - anything left open: failed tasks, stray changes, external reviews that didn't run;
   - every `[decision]` and `[deviation]` from the workers, or "no decisions or deviations were reported";
   - in a worktree, its path and branch.

Never push and never open a PR. Tell the user that `/ship` or `/rex-flow:release` take it from here when they're ready.
