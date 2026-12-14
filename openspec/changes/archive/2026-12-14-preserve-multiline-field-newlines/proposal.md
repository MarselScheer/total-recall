## Why

`total-recall-capture--normalize-text`, called from `total-recall-capture--postprocess`, collapses every newline in `:definition`, `:notes`, `:analogy` (and the unused `:prerequisites`, `:source-lang`, `:target-lang`, `:part-of-speech`) into a single space. Multi-line technical content — a layered explanation, a numbered procedure, an OSI layer table, a code block — is therefore mangled into one paragraph at capture time. Because the edit flow reuses the same parser, every edit re-applies the same damage to already-flattened text.

## What Changes

- Replace the blanket newline collapse with two per-field policies in `total-recall-capture--postprocess`:
  - **Single-line fields** (`:term`, `:source-lang`, `:target-lang`, `:part-of-speech`) keep the existing behaviour: newlines and their surrounding whitespace collapse to one space.
  - **Content fields** (`:definition`, `:notes`, `:analogy`, `:prerequisites`) keep interior newlines; only leading/trailing whitespace is trimmed (the parser already trims each value).
- Make the capture parser's continuation-line contract explicit: continuation lines are joined to the current field with `\n`, not with a space.
- Verify and, where needed, fix the edit round-trip (`total-recall-edit--prefill` → `total-recall-capture--parse`): a multi-line value is emitted as `key:: first-line` followed by continuation lines, and parses back to the identical multi-line string.
- Render multi-line values on reveal (`total-recall-train--render-card` / `total-recall-train--render-field`) so they appear as separate lines rather than a single run-on paragraph.
- Update the `capture` spec, whose current scenario "Continuation lines are joined" encodes the flattening as intended behaviour, and the `training` spec for reveal rendering and the edit round-trip.
- No storage, item-model, schedule or template-format change: newlines survive the existing JSON persistence unchanged.

## Capabilities

### New Capabilities

*None.*

### Modified Capabilities

- `capture`: continuation lines join with a newline; content fields (`:definition`, `:notes`, `:analogy`, `:prerequisites`) preserve interior line breaks while single-line fields are still collapsed.
- `training`: the reveal renders multi-line field values as separate lines, and the edit prefill/parse round-trip preserves multi-line values verbatim.

## Impact

- **`total-recall-capture.el`**: `total-recall-capture--postprocess` and `total-recall-capture--normalize-text` gain per-field policy; parser docstring updated. The parser's joining logic itself is unchanged.
- **`total-recall-edit.el`**: `total-recall-edit--prefill` may need to emit continuation lines safely for multi-line values (current output is already multi-line; needs a regression test).
- **`total-recall-train.el`**: `total-recall-train--render-card` / `total-recall-train--render-field` already `insert` raw values; verify multi-line values render as multiple lines and add coverage.
- **`tests/test-capture.el`**, **`tests/test-edit.el`**, **`tests/test-train.el`**: new ERT coverage; the existing continuation-line test asserts the old flattening and must be updated with the spec.
- **Specs**: `openspec/specs/capture/spec.md`, `openspec/specs/training/spec.md`.
- No schema, storage, or API changes; no migration needed for existing items (already-flattened items stay as they are until edited).
