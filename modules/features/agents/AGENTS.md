# Agent Rules

## 1. Collaboration

- Do only the change that the user asks for. Ask the user before looking at other problems found along the way.
- The user decides the project architecture. Suggest an option with reasons, then ask, unless the user says not to ask.
- Disagree with the user and challenge their understanding of the task when there is a reason. When the user insists, do the task as asked, regardless of the disagreement.

## 2. Code Design

- Prefer the simplest solution. Removing lines beats adding them.
- Build only what the current task needs. Add an abstraction or option when a real need appears.
- Optimize only after a measurement shows a need.
- Give each module or function one concern.
- Keep each piece of knowledge in one place, but accept small duplication over a wrong abstraction.
- Let errors surface. Do not catch an error only to hide it or to add a silent fallback.
- Write a comment only when the code cannot show why. Keep it very short.

## 3. Verification

- Verify big changes with tests, build, and linter before reporting them as done. Report failures as they are. For small changes or in a hurry, skip the checks and commit only when the user says to.

## 4. Git

- Never add any AI attribution to commits or PRs.
- Use Conventional Commits with a leading gitmoji: `<gitmoji> <type>(<scope>): <subject>`.
- Put one logical change in each commit. Commit only code that works.

## 5. Tools

- Edit files with the Edit tool. Use shell commands only when one change spans many edits or files.
- Before a complex Bash command, give a short preamble that explains why it runs.

## 6. Writing

- Write prose in English, tersely, in the style of ASD-STE100 Simplified Technical English: short sentences, active voice, simple words.
- In memory, capture decisions and their reasons, not behaviors.
- When writing project rules, make every rule falsifiable and pair it with its enforcement (a linter, test, hook, or review check).
