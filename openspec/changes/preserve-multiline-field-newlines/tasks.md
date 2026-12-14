# Tasks

## 1. Capture parser: per-field newline policy

- [ ] 1.1 Update `test-capture-parse-continuation-lines` in `tests/test-capture.el` to expect the newline-joined value (`:definition "a long\ndefinition that continues"`) instead of the flattened one. Run `mise run test` and confirm this test **fails** (RED).
- [ ] 1.2 Add ERT tests in `tests/test-capture.el` for the content-field policy: `:definition`, `:notes`, `:analogy`, and `:prerequisites` keep interior line breaks, an indented continuation keeps its indentation, and leading/trailing whitespace is still trimmed. Run the suite and confirm the new tests **fail** (RED).
- [ ] 1.3 Add ERT tests in `tests/test-capture.el` for the collapsed fields: `:term`, `:source-lang`, `:target-lang`, and `:part-of-speech` still collapse interior newlines into a single space. Run the suite and confirm these tests **pass** before the fix (they guard against over-correcting).
- [ ] 1.4 Split the normalization key list in `total-recall-capture--postprocess` in `total-recall-capture.el` into a collapsed set (`:term`, `:source-lang`, `:target-lang`, `:part-of-speech`) and a preserved set (`:definition`, `:notes`, `:analogy`, `:prerequisites`), and update the docstrings of `total-recall-capture--postprocess`/`total-recall-capture--normalize-text` and the parser to state that continuation lines join with newlines. Run `mise run test` and confirm every capture test **passes** (GREEN).
- [ ] 1.5 Add an ERT test in `tests/test-capture.el` that commits `definition:: line one` plus a continuation line `line two` and asserts the item loaded back from the storage adapter has `:definition "line one\nline two"`. Run the suite and confirm it passes.

## 2. Edit round-trip for multi-line values

- [ ] 2.1 Add an ERT test in `tests/test-edit.el` asserting `total-recall-edit--prefill` emits a multi-line `:definition` as `definition:: first-line` followed by continuation lines, and that parsing the prefill with `total-recall-capture--parse` returns the original multi-line value unchanged. Run the suite and confirm it passes; if it fails, adjust `total-recall-edit--prefill` in `total-recall-edit.el` so continuation lines survive (without re-indenting them).
- [ ] 2.2 Add an ERT test in `tests/test-edit.el` for the full item-level round-trip: open the edit buffer for an item whose `:definition`, `:notes`, and `:analogy` are multi-line, commit without changes, reload from the adapter, and assert all three values are identical to the originals. Run the suite and confirm it passes.

## 3. Training reveal renders multi-line values

- [ ] 3.1 Add an ERT test in `tests/test-train.el` asserting `total-recall-train--render-field` inserts a multi-line value as separate lines and applies the given face across all of its lines. Run the suite and confirm it passes; if it fails, extend the face property range in `total-recall-train--render-field` in `total-recall-train.el` to cover the whole value.
- [ ] 3.2 Add an ERT test in `tests/test-train.el` asserting `total-recall-train--render-card` shows a revealed multi-line `:definition` across multiple lines, and that a backward card shows its multi-line definition prompt across multiple lines. Run the suite and confirm it passes.
- [ ] 3.3 Add an ERT test in `tests/test-train.el` asserting a revealed multi-line `:notes` is rendered under the "Notes" heading on separate lines with `total-recall-train-notes-face`. Run the suite and confirm it passes.

## 4. Integration check

- [ ] 4.1 Run `mise run test` with the full ERT suite and confirm every test passes with no regressions. Run `openspec validate preserve-multiline-field-newlines --strict` and confirm the change validates.

## Workflow follow-up

- Archive the change once implementation and review are complete, which applies the `capture` and `training` deltas to the main specs.
