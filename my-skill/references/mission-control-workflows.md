# Mission Control Workflows

Agent orchestration patterns for intake, delegation, and status — aligned with OpenClaw / mission-control style setups.

## Overview

Mission control treats work as **tasks** with explicit state, one **owner** agent at a time, and **checkpoints** before handoff. Humans or a lead agent act as controller; workers execute scoped subtasks.

## Workflow 1: Task intake

**Trigger:** User request, webhook, cron, or queue message.

| Step | Action | Output |
|------|--------|--------|
| 1 | Normalize request into a task record (title, goal, constraints) | `task.json` or ticket ID |
| 2 | Classify: debug / config / code / ops | `type`, `priority` |
| 3 | Attach context paths (repo, env, logs) | `context[]` |
| 4 | Assign default owner or leave `unassigned` | `owner`, `status: queued` |

**Intake template (copy-ready)**

```markdown
## Task
- ID: MC-YYYYMMDD-NNN
- Goal: [one sentence]
- Type: debug | config | implement | ops
- Constraints: [time, no prod writes, etc.]
- Context: [paths, URLs, error snippets]
- Success: [how we know it's done]
```

## Workflow 2: Delegation

**Trigger:** Task is `queued` and a worker is available.

| Step | Action |
|------|--------|
| 1 | Controller picks worker by `type` (e.g. Docker → debug skill, API → openrouter doc) |
| 2 | Scope the subtask (max files, read-only, no git push unless asked) |
| 3 | Pass structured handoff: goal + constraints + links to references |
| 4 | Set `status: in_progress`, `owner: <agent_id>` |

**Handoff message shape**

```text
TASK: MC-20250529-001
GOAL: Fix container restart loop for openclaw gateway
CONSTRAINTS: No force push; read-only unless fix confirmed
READ FIRST: references/docker-debug.md
REPORT: status + commands run + next step
```

Avoid vague delegation ("fix everything"). One measurable goal per subtask.

## Workflow 3: Status checks

**Trigger:** Timer, user ping, or subagent completion.

| Check | Question | Pass criteria |
|-------|----------|---------------|
| Heartbeat | Is owner still active? | Update within SLA (e.g. 15 min) |
| Blockers | Any `blocked` flag? | Document blocker + who unblocks |
| Artifacts | Logs, diff, or summary present? | Linked in task record |
| Verification | Did we run the agreed test? | Command output or checklist tick |

**Status values**

```text
queued → in_progress → review → done
              ↓
           blocked
              ↓
           cancelled
```

**Controller status prompt (for lead agent)**

```text
List all tasks where status != done.
For each: ID, owner, last update, blocker, next action.
```

## Workflow 4: Completion and handback

| Step | Action |
|------|--------|
| 1 | Worker sets `status: review` with summary + verification steps |
| 2 | Controller validates against Success criteria |
| 3 | If pass → `done`; if fail → new subtask with gap noted |

**Completion summary template**

```markdown
## Done: MC-YYYYMMDD-NNN
- Root cause: ...
- Changes: [files/commands only]
- Verified: [command + expected output]
- Follow-ups: [optional, numbered]
```

## Escalation rules

1. **Same error twice** — stop retry loop; escalate to human with full logs.
2. **Missing secrets** — run `scripts/check-env.ps1`; do not guess keys.
3. **Cross-system** (Docker + API + git) — split into parallel subtasks with one owner each.

## Integration map

| Problem area | Reference |
|--------------|-----------|
| Containers / compose | `references/docker-debug.md` |
| OpenRouter / models | `references/openrouter-config.md` |
| Env validation | `scripts/check-env.ps1` |
| General debug steps | `SKILL.md` |

## Anti-patterns

- Delegating without Success criteria.
- Multiple owners on one task without explicit merge step.
- Marking `done` without verification output.
- Spawning unbounded subagents for the same subtask (use resume/follow-up instead).
