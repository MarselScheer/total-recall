## Context

See proposal.md for motivation. Current state relevant to the approach:

- `total-recall-capture--parse` already joins continuation lines with `"\n"` and then `string-trim`s each field value. Nothing in the parser destroys line breaks.
- `total-recall-capture--postprocess` then runs `total-recall-capture--normalize-text` over a hard-coded key list, replacing `[ \t]*\n[ \t]*` with a single space. This is the only place newlines are lost.
- `total-recall-edit--prefill` emits `key:: value` with `format`, so a value containing newlines is emitted as a header line plus unindented continuation lines, which the parser reads back. The mechanism is already in place but untested.
- `total-recall-train--render-field` and `total-recall-train--render-card` `insert` raw strings into a `fundamental-mode` buffer, so literal newlines are already displayed as line breaks.
- Storage serializes items to JSON; newlines round-trip unchanged through `json-encode`/`json-read`.
- The `capture` spec's "Continuation lines are joined" scenario currently asserts the flattening, so spec and code must change together.

## Goals / Non-Goals

**Goals:**

- One normalization policy per field kind, expressed in one place (`total-recall-capture--postprocess`).
- Multi-line `:definition`, `:notes`, `:analogy`, `:prerequisites` survive capture → storage → edit → reveal unchanged.
- Single-line fields keep the current compact-card behaviour.

**Non-Goals:**

- Reconstructing line breaks for items already flattened in storage (the information is gone).
- Escaping or quoting continuation lines that happen to look like `key:: value` headers.
- Rich-text, markdown, or soft-wrap rendering in the training buffer.
- Any change to the org-capture template, item schema, or storage format.

## Decisions

### Decision: Two key lists in `--postprocess`, not a new option or a rewritten normalizer

Keep `total-recall-capture--normalize-text` as-is and split the caller's field list:

- collapse: `:term`, `:source-lang`, `:target-lang`, `:part-of-speech`
- preserve (trim only, which the parser already does): `:definition`, `:notes`, `:analogy`, `:prerequisites`

Rationale: the normalization is what protects the card front (`:term` is the forward prompt and must stay one line) and the language/part-of-speech metadata. Content fields have no such constraint. The change is a two-list `dolist`, so the blast radius is a few lines in one function.

**Alternatives considered:**

- *Remove normalization entirely.* Would let `:term` contain newlines, breaking the forward prompt and any one-line assumption elsewhere (search/filtering). Rejected.
- *Make collapsing configurable (`defcustom`).* Adds a config surface and a second code path for behaviour that is purely field-dependent, not user-dependent. Rejected as premature.
- *Collapse whitespace runs too (e.g. also squash `  ` to ` `).* Out of scope; the bead targets line breaks only.

### Decision: Do not change the parser's joining logic

Continuation lines are joined with `"\n"` and the field value is trimmed. That is exactly the target behaviour, and the edit flow depends on it. Only the postprocess step is changed. This keeps the fix local and avoids touching the examples parser, which already has its own multi-line rules.

### Decision: Do not re-indent continuation lines in `--prefill`

Prefill keeps emitting continuation lines at column 0. Re-indenting them would either change stored values (the parser preserves continuation indentation, which is what makes code blocks and tables work) or require a dedent rule in the parser that would silently strip user indentation at capture time.

Consequence: a continuation line that itself starts with `key::` (e.g. a C++ line `std::vector<int> v;`) is still parsed as a new field. This is a pre-existing, documented limitation of the line-oriented format; the mitigation available to users today is to indent such lines (any leading whitespace defeats the header regex, which is anchored at column 0) — and since indentation is preserved verbatim, that round-trips correctly.

### Decision: No rendering code change expected; lock the behaviour with tests

`insert` of a multi-line string already produces multiple display lines, both for the card prompt/answer and for `--render-field`. Rather than splitting values line-by-line and inserting them individually (which would need padding/face bookkeeping and could introduce trailing whitespace), rely on `insert` and add ERT coverage that asserts a multi-line `:definition`/`:notes` appears as multiple lines with the face applied across all of them.

If the tests reveal a problem (e.g. the face range excludes later lines), the fix stays inside `--render-field`: extend the property range over the whole inserted value.

## Risks / Trade-offs

- **Continuation lines that look like field headers** → Pre-existing limitation, now more visible because values are multi-line. Documented in the design and mitigated by indenting such lines; no escaping is introduced in this change.
- **Indentation is preserved verbatim, including a continuation line's leading space** → Users who indent continuation lines for readability will see that indentation in the rendered card. Accepted as the cost of preserving code blocks and tables; the field value's leading/trailing whitespace is still trimmed.
- **Existing items stay flattened** → No migration is possible (the original breaks were discarded at capture time). Editing an affected item will not restore its structure; only newly captured or newly re-typed content benefits.
- **Card front no longer normalizable for content fields** → A definition pasted with hard-wrapped lines now shows those wraps. That is the requested behaviour; the `:term` that users grade against is still one line.

## Migration Plan

No migration or data change. New behaviour applies to subsequent captures and edits. Rollback is reverting the two key lists in `--postprocess`.

## Open Questions

None.
