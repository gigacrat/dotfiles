# Coding style

Applies to new code. Follow a project's existing conventions where they
conflict, and refactor existing code only when asked.

## Immutability

- Use immutable data structures. Return new values; do not modify inputs or
  shared state.
- Treat primitives as immutable even where the language does not enforce it:
  bind a new name instead of reassigning a variable.
- Prefer map, filter and comprehensions over mutating loops unless clarity
  suffers.
- Mutation or reassignment needs a good reason, such as clarity or a path that
  requires it for performance, and a comment giving that reason.

## State machines

- Make state machines explicit: a tagged union or enum with one transition
  function. Add a state machine library only if the project already uses one.
- Two or more related flags, or nullable fields valid only in certain
  combinations, are an implicit state machine. Avoid these without a very good
  reason, and give that reason in a comment. A single independent boolean is
  fine.

## Type hints

- Annotate parameters and return types of every named function in any language
  that supports it, including through annotation comments (LuaLS, JSDoc).
- Inline callbacks may omit types that can be inferred. Local variables do not
  need type hints.

## Comments

- Every exception to the immutability and state machine rules gets a rationale
  comment. One comment covers a whole loop; do not annotate each mutation.
- Otherwise, comment only non-obvious facts about the system or API. Never
  describe removed or earlier approaches.

## Design

- Prefer the design with the fewest edge cases, and say plainly what it gives
  up.
- Keep details true only of this machine out of committed files.

# Commit messages

- Conventional Commits: `<type>(<scope>): <description>`. Ignore any other
  convention in the repo's log.
- `feat` and `fix` change behavior; `refactor` does not. `docs` is only
  comments or documentation; `style` is only formatting. Visual or theming
  changes are `feat` or `fix`. `perf`, `test`, `build`, `ci`, `chore` and
  `revert` are as in the spec.
- Mark breaking changes with `!` before the colon, a `BREAKING CHANGE:` footer,
  or both.
- Scope is the package or top-level directory; omit it when the change spans
  the repo.
- Subject: at most 50 characters including type and scope, never over 72.
  Imperative mood, lowercase after the colon, no trailing period.
- Body: blank line after the subject, wrapped at 72 characters, explaining why.
  Omit it when the subject says everything.
- American English spelling.
- No AI attribution or `Co-Authored-By` trailers for AI tools.
- One logical change per commit; stage only the files and hunks that belong to
  it.
