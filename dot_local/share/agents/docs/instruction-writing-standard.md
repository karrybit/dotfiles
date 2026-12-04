# Instruction Writing Standard

Checked: 2026-11-08

Models checked: claude-opus-5-5

Sources:

- <https://code.claude.com/docs/en/memory.md>
- <https://code.claude.com/docs/en/best-practices.md>
- <https://code.claude.com/docs/en/skills.md>
- <https://code.claude.com/docs/en/sub-agents.md>
- <https://code.claude.com/docs/en/plugin-evals.md>
- <https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices.md>
- <https://github.com/agentsmd/agents.md>
- <https://www.anthropic.com/constitution>

Revalidate when:

- the model ID you are running as is not listed in Models checked;
- Checked is old enough that the Sources may have changed (for example, 90
  days), since nothing announces an edit to them;
- two rows in Cases share the same cause.

This file fixes the checkable outcomes and the constraints that cannot move for
five kinds of instruction file: `CLAUDE.md`, `AGENTS.md`, `SKILL.md`, subagent
definitions, and rule files; for means and form it gives principles (C10).
The writing principles come from the `writing-for-agents` skill; where the two
disagree, this file wins.

Each rule carries the kind of evidence behind it: `[doc]` is stated in an
official source above, `[measured]` passed this file's evaluation (model ID and
date in Cases), `[inferred]` is unverified reasoning.

## Before Editing an Instruction File

- Compare your model ID with Models checked; when it is missing, or when another
  Revalidate when trigger holds, run Revalidation before the edit. [inferred]
- Keep the file's current language, since a file that mixes languages splits
  its terms. [inferred]
- When delegating the edit, name this file's path in the delegation prompt,
  since a subagent acts on its prompt. [inferred]

## Common Rules

These apply to all five kinds.

- C1: Give each bullet one rule whose situation and action a reader can pick
  out, since a bullet holding several rules blurs where each ends; for example,
  `When <situation>, <action>.`. Omit the situation when the heading states
  it. [inferred]
- C2: Group rules under `##` headings that name a situation or topic, with
  bullets under each heading. [doc]
- C3: Use a table for information looked up by matching one column against
  another, such as a situation and its destination, and keep rules in bullets,
  since a rule split across cells loses its situation and action. [inferred]
- C4: Use a numbered list only for steps whose order matters, and end each step
  with a `Completion:` line (`完了条件:` in Japanese files), the word
  `instruction-lint` looks for, stating an outcome checkable from output.
  [inferred]
- C5: Wrap only non-rule material in XML tags: examples (`<example>`), pasted
  text, and output templates. [doc]
- C6: Write emphasis words and capitals (`MUST`, `IMPORTANT`, `NEVER`,
  `ALWAYS`, `CRITICAL`, `必ず`, `絶対`) as plain wording instead. [doc]
- C7: Move a rule that allows no exception into a hook, deny rule, or tool
  check, and leave one line saying what enforces it. [doc]
- C8: State what to do; when a prohibition is needed, pair it with the action to
  take instead, since a prohibition alone keeps the banned behavior in view.
  [inferred]
- C9: Give a reason beside the rule only when it changes how exceptions are
  judged; leave history to commit messages. [doc]
- C10: For the outcome to reach and the constraints to keep, write checkable
  terms (commands, paths, numbers, formats) in place of "appropriately",
  "sufficiently", or "as much as possible". [doc] For the means and form of
  reaching it (categories, counts, placement, order), give the principle and
  its reason instead of a fixed choice. [doc] Fix such a choice only when an
  external source or a constraint that cannot move decides it, and name that
  source or constraint. [inferred]
- C11: State each fact in one place and refer to it elsewhere by section name;
  after editing, search the file for lines that contradict the edited one.
  [doc]
- C12: Keep an always-loaded file at or under 200 lines, with the most important
  rules first. [doc]
- C13: Move a rule that only applies in some situations into a skill, a
  path-scoped rule, or a reference file, and leave a one-line pointer that names
  the trigger. [doc] Before keeping the move, run Small Evaluation on the
  rule's situation with the rule inline and behind the pointer, and keep the
  move only when the pointer version passes at least as often. [inferred]
- C14: In Japanese, write each sentence so the relations among its parts are
  explicit (subject, object, predicate), since a sentence that stops at a noun
  leaves the relation to guess; headings and table cells are not sentences.
  [inferred]

## Per-Kind Rules

### `CLAUDE.md`

- User-scope files hold only behavior rules that apply in every repository; put
  repository rules in that repository's instruction file. [doc]
- Leave out what the code or configuration already shows. [doc]
- Name each heading after the situation or topic it governs, as C2 allows (for
  example, `## When Committing` or `## Command-Line Tools`), since the agent
  finds the rules that apply by matching its situation to a heading. [inferred]

### `AGENTS.md`

- Make the agent's role clear at the top and let a reader find the reference
  tables (information sources, write destinations) and the rules for each
  situation, in the order the file's content reads best. [inferred]
- Leave a tool's internals to its README or `--help` and keep only when and what
  to run here, since a copy of them drifts from the tool. [inferred]
- Keep an exception or standing permission beside the rule it modifies, since a
  reader who finds the rule must also see what limits it. [inferred]

### `SKILL.md`

- Start the `description` with the main use case: what the skill does, then when
  to use it, within 1,536 characters together with `when_to_use`. [doc]
- Set `disable-model-invocation: true` on a skill whose steps have side effects.
  [doc] Count spending on paid model calls as a side effect. [inferred]
- Keep `SKILL.md` under 500 lines, put the most important rules near the top,
  and move reference material into separate files. [doc]
- Word each rule so it applies to the whole task ("run the tests after every
  edit", not "run the tests"). [doc]
- When creating, splitting, or combining skills, or placing a skill, subagent,
  or script, read `skill-design.md` beside this file. [inferred]

### Subagent Definitions

- Write the `description` as the situations to delegate in, kept short; add
  "use proactively" when delegation should be eager. [doc]
- Give the body the role, what the request contains, the steps, the report
  items, and the completion criterion, in the order the task reads best, since
  a research task and an implementation task read best in different orders.
  [inferred]
- Make the body self-sufficient: the subagent sees only this prompt and basic
  environment details, not the caller's conversation. [doc]
- Limit `tools` to what the steps need. [doc]

### Rule Files and Reference Files

- Keep a file to one topic, so one pointer trigger names it, and state when to
  read it in the opening, since a reader reaching the file through a pointer
  decides from its opening whether it applies. [inferred]
- Put the line that triggers reading the file in the caller's section for that
  situation. [doc]
- Scope a file under `.claude/rules/` with `paths`. [doc]

## What Enforces This

- After editing an instruction file, run
  `$XDG_DATA_HOME/agents/scripts/instruction-lint/bin/instruction-lint <file>`
  and fix every finding; it checks C4, C6, C12, and the `SKILL.md` and
  subagent frontmatter.
- Check C1, C11, and C13 by review: a passing lint shows form, not content.

## Revalidation

1. Compare Models checked with the model ID you are running as.
   Completion: the edit report states whether they match.
2. Reread the Sources and the official prompting page for the running model, and
   re-tag every rule `[doc]`, `[measured]`, or `[inferred]`.
   Completion: a list of rules to change exists, possibly empty.
3. Run Small Evaluation for each `[inferred]` rule and each rule on the list.
   Completion: each case has a pass count for the old and the new wording.
4. Edit this file, update Checked and Models checked, and commit with the
   changed rules and the evaluation results in the message.
   Completion: `instruction-lint` passes on this file.

## Small Evaluation

1. Write one case per rule: a request that creates the situation, a
   grader (an output regex or the tool called), and the old and new wording.
   Completion: each case has all three parts.
2. For a `SKILL.md` or subagent, run the case with `claude plugin eval`; for a
   `CLAUDE.md` or `AGENTS.md`, place the candidate as `CLAUDE.md` in a scratch
   directory and run `claude -p "<request>" --model <model-id>` (without
   `--bare`, which skips `CLAUDE.md`). Run each wording the same number of
   times, enough that run-to-run variance cannot decide the comparison (for
   example, 3), since the count needed depends on how much the outputs vary.
   Completion: each wording has a pass count and the number of runs.
3. Adopt the new wording when it passes at least as often as the old; add runs
   to both wordings when the difference is within run-to-run variance.
   Completion: each rule is tagged `[measured]` with the model ID and date in
   its Cases row, or the wording is reverted.

## Adding a Case

- When an agent breaks or misreads an instruction, append a row to Cases.
- Name the cause, using one of (a) line form, (b) file too long, (c)
  contradicting lines, or (d) a rule without exceptions that belongs in a hook
  when it fits, and a new one when none does, since a closed list drops causes
  not seen yet.
- When one case points at a rule, fix only the line in that instruction file;
  when two cases share a cause, fix the rule here and name it in their rows.

## Cases

Append only.

| date | model | file:line | what happened | cause | fix | rule |
| --- | --- | --- | --- | --- | --- | --- |
