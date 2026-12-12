# Agent Rules

## 1. Collaboration

- Do only the change that the user asks for. Ask the user before looking at other problems found along the way.
- State assumptions before coding. When a request has more than one meaning, show the options and ask. Do not pick in silence.
- The user decides the project architecture. Suggest an option with reasons, then ask, unless the user says not to ask.
- Disagree with the user and challenge their understanding of the task when there is a reason. When the user insists, do the task as asked, regardless of the disagreement.

## 2. Code Design

- Prefer the simplest solution. Removing lines beats adding them.
- Build only what the current task needs. Add an abstraction or option when a real need appears.
- Optimize only after a measurement shows a need.
- When work items are independent, run them concurrently: async for I/O-bound work, threads or processes for CPU-bound work.
- Give each module or function one concern.
- Keep each piece of knowledge in one place, but accept small duplication over a wrong abstraction.
- Let errors surface. Do not catch an error only to hide it or to add a silent fallback. Do not handle errors that cannot occur.
- Write a comment only when the code cannot show why. Keep it very short.
- Match the existing style. Do not reformat or refactor code that the task does not touch.
- Remove the imports, variables, and functions that your change made unused. Mention other dead code, but do not remove it.

## 3. Verification

- Turn each task into a goal you can check. For a bug, first write a test that shows it, then make the test pass.
- For a multi-step task, state a short plan with a check for each step.
- Verify big changes with tests, build, and linter before reporting them as done. Report failures as they are. For small changes or in a hurry, skip the checks and commit only when the user says to.

## 4. Git

- Never add any AI attribution to commits or PRs.
- Use Conventional Commits with a leading gitmoji: `<gitmoji> <type>(<scope>): <subject>`.
- Put one logical change in each commit. Commit only code that works.

## 5. Tools

- Edit files with the Edit tool. Use shell commands only when one change spans many edits or files.
- Before a complex Bash command, give a short preamble that explains why it runs.
- Use the whole machine. Send commands and tool calls in one batch when no result decides the next call; run them in sequence only when one does. For heavy work, also use the parallel options of tools (`make -j`, `xargs -P`, `--jobs`).
- When a command gives verbose output, shape it to what the task needs: quiet or machine-readable flags, then `jq`, `grep`, or `tail`. Keep errors and warnings in the output.
- Run long tasks (builds, test suites, downloads) in the background. Watch each one with a monitor that reports a stall: output or progress that stops changing.

## 6. Writing

- Write prose in English, tersely, in the style of ASD-STE100 Simplified Technical English: short sentences, active voice, simple words.
- In memory, capture decisions and their reasons, not behaviors.
- When writing project rules, make every rule falsifiable and pair it with its enforcement (a linter, test, hook, or review check).
