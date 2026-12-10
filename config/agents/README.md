# Agentic Library

My collection of skills for agentic coding, or kompis-kodning as I call it. Some I wrote myself; the rest come from the sources below.

## Sources

The list the update task installs from lives in its script (see [Install](#install)); this is the same list with a few words on each.

- [Matt Pocock's skills](https://github.com/mattpocock/skills) - every skill in the repo, including the engineering-flow skills (`ask-matt`, `code-review`, `to-spec`, `to-tickets`, `triage`, `wayfinder`, `setup-matt-pocock-skills`)
- [Dietrich Gebert's ponytail](https://github.com/DietrichGebert/ponytail) - the `ponytail` skill, which makes your AI agent think like the laziest senior dev in the room
- [Peter Yang's no-ai-slop](https://github.com/petergyang/no-ai-slop) - the `no-ai-slop` skill
- [Ayoub Ghriss's i-have-adhd](https://github.com/ayghri/i-have-adhd) - the `i-have-adhd` skill for ADHD-friendly outputs, no ADHD diagnosis needed
- [CoSAI's Project CodeGuard](https://github.com/cosai-oasis/project-codeguard) - the `codeguard` skill, security skills and rules for AI coding agents
- [Cloudflare's security-audit-skill](https://github.com/cloudflare/security-audit-skill) - the `security-audit` skill, for multi-phase security audits with independently verified, machine-readable findings
- [My own writing-review](./skills/writing-review) - the `writing-review` skill, which reviews blog post drafts (including SEO and accessibility) and tracks my fixes across rounds


Matt Pocock's skills have helped me a lot. Instead of one-shot prompting, they turn agentic coding into an actual workflow (triage, spec, tickets, implementation, review), which is what keeps code quality up when you're moving fast. Good pick for a serious software engineer who wants AI to speed up the work without cutting corners on quality.

Peter Yang's `no-ai-slop` catches the tells that give AI-written text away - throat-clearing openers, "it's not X, it's Y" contrasts, fake-profound kickers - and edits them out while keeping your actual voice. The result reads like you wrote it, not like a model smoothed it over.

## Layout

This repo is the single source of truth. Files live here once and get symlinked out to wherever each agent/tool expects to find them - `AGENTS.md` to `~/.claude/CLAUDE.md`, each folder under `skills/` to `~/.claude/skills/<name>`, and so on for other tools as they're added. Edit the source here, never the symlink target; the link just satisfies each tool's own naming and location conventions.

The links in my home directory (`~`), where `<skill>` stands for one link per folder under `skills/`:

```text
~
├── .agents -> /Users/peter/.config/agents
├── .claude
│   ├── CLAUDE.md -> /Users/peter/.dotfiles/config/agents/AGENTS.md
│   └── skills
│       └── <skill> -> /Users/peter/.dotfiles/config/agents/skills/<skill>
├── .config
│   ├── agents
│   │   ├── AGENTS.md -> /Users/peter/.dotfiles/config/agents/AGENTS.md
│   │   ├── README.md -> /Users/peter/.dotfiles/config/agents/README.md
│   │   └── skills -> /Users/peter/.dotfiles/config/agents/skills
│   └── opencode
│       ├── .gitignore
│       ├── AGENTS.md -> /Users/peter/.dotfiles/config/agents/AGENTS.md
│       ├── opencode.json -> /Users/peter/.dotfiles/config/opencode/opencode.json
│       ├── plugins
│       └── skills
│           └── <skill> -> /Users/peter/.dotfiles/config/agents/skills/<skill>
└── .gemini
    └── config
        ├── AGENTS.md -> /Users/peter/.dotfiles/config/agents/AGENTS.md
        └── skills
            └── <skill> -> /Users/peter/.dotfiles/config/agents/skills/<skill>
```

## Install and update skills

### Install

I am using [`npx skills`](https://www.npmjs.com/package/skills) to install all my skills, wrapped in a mise task that holds the list of skills I want. It needs `node` (for `npx`) and `jq` on the `PATH`, and the repo's `mise.toml` trusted (`mise trust`):

```bash
mise run agents:skills:update
```

To preview the skills that would be added or removed without changing the repo, add `-n` (`--dry-run`). The script's tests live in [`etc/mise/tests/agents/skills/update.bats`](../../etc/mise/tests/agents/skills/update.bats) and run with `mise run test agents:skills:update` (`mise run test` runs every test in the repo). They use a fake `npx`, so nothing is downloaded.

The list of skills lives in [`etc/mise/tasks/agents/skills/update`](../../etc/mise/tasks/agents/skills/update), the script behind the `agents:skills:update` task: one line per repository, optionally followed by the skill names to pick from it. To add or drop a skill, edit the list and run the task again.

If two sources ship a skill with the same name, the task stops. Install one of them under another name with `skill=new-name`, alone on its line:

```bash
"mattpocock/skills tdd=matt-tdd"
```

### Update

Installing skills works just fine, but updating is problematic. If a skill has been updated upstream, `npx skills` picks up the change, but if it has been deleted, `npx skills` has no way of knowing and the old copy stays.

The task works around this by reinstalling everything from scratch, so skills removed upstream disappear here too:
1. Install every skill in the list into a temporary folder. If any install fails, the task stops and `skills/` is left untouched; fix the source line and run it again.
1. Copy the skills I wrote myself (the `own_skills` list in the task) into the temporary folder, since they don't exist upstream.
1. Replace `skills/` with the temporary folder.

Since everything is in my dotfiles Git repository, I am not afraid of losing anything. `git status` shows what was added, updated, or removed.

The task only updates this repo. Each agent sees the changes after the next dotfiles install, which links new skills into its skills folder and removes links to skills that are gone.

The task also writes [`skills-sources.json`](./skills-sources.json), grouped by source repository: each group has the commit, a GitHub link, and its skills mapped to their folder in that repository (my own skills are under `local`). When a skill changes, `git diff` on that file shows which repository it came from and which commit it moved to. To look one up: `jq 'to_entries[] | select(.value.skills.tdd) | .key' config/agents/skills-sources.json`.

## AGENTS.md

The baseline instruction set every agent gets loaded with, regardless of task or tool: be concise, ask before ambiguous or hard-to-reverse changes, verify instead of guessing, never claim AI authorship in commits or docs, and so on. It's organized into sections:

- **Instruction Precedence** - this file wins over mid-session instructions, and conflicts get flagged instead of silently followed
- **Session Start** - startup habits (startup marker, skill check, re-stating constraints after compaction)
- **Response Style** - tone, formatting, what to skip
- **Uncertainty** - when to ask vs. proceed on an assumption
- **Evidence** - how much investigation a change warrants before touching code
- **Scope & Design** - YAGNI, reuse, dependency hygiene
- **Testing & Completion** - verification standards, when to call something done
- **Safety & Boundaries** - secrets, destructive commands, injection risks
- **Git & PRs** - commit and PR conventions

These are personal defaults that apply everywhere, not project rules - project-specific instructions belong in each project's own `CLAUDE.md`/`AGENTS.md`, which layers on top of this one.

## Skills

Each skill lives in its own folder under [`skills/`](./skills), with a `SKILL.md` describing what it does and when to use it. [`skills-sources.json`](./skills-sources.json) lists every installed skill with the repository and commit it came from.
