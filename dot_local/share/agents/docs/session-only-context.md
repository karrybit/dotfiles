# Session-Only Context

Read when: writing a code comment, commit message, PR or issue body or comment,
or committed document, or delegating that writing.

## Rules

- Session-only context is anything a reader outside this session could not
  resolve: labels invented to organize this session's work ("Tier2", "wave 3"),
  progress framed against a private artifact, and the agent harness's own
  mechanism names rather than the project's. It binds code comments, commit
  messages, PR and issue bodies and comments, and any committed document.
- State the underlying fact instead of the mechanism that produced it: "this
  test cannot run in this environment, for reasons unrelated to the change",
  not the flag that worked around it.
- When delegating comment-, PR-, or document-writing, give the subagent only
  facts traceable to the repository, since background context in a delegation
  prompt tends to be echoed verbatim into its output.
- Read that output against these rules yourself before it is published; only
  the delegating session knows what is session-only.
