## MODIFIED Requirements

### Requirement: User can reveal the answer
The system SHALL reveal the answer side of the current card when the user presses SPC, and SHALL display all non-nil item fields and the current direction's schedule metadata. Multi-line field values SHALL be displayed with their line breaks intact.

#### Scenario: Reveal shows the answer and all item fields `[SC-2026-09-09_18-29-07-27]`
- **WHEN** the user presses SPC on a card with hidden answer
- **THEN** the answer side SHALL be displayed
- **AND** all non-nil item fields SHALL be shown below the answer: `:tags`, `:depth`, `:examples`, `:notes`, `:analogy`
- **AND** the schedule metadata for the current direction SHALL be shown: `:repetitions`, `:last-review`, `:lapses`
- **AND** the grading keys SHALL become enabled

#### Scenario: Multi-line answer is revealed across multiple lines `[SC-2026-12-14_10-49-28-12]`
- **WHEN** the answer is revealed and the answer side contains line breaks (for example a `:definition` of `"line one\nline two"`)
- **THEN** each line SHALL appear on its own display line
- **AND** the line breaks SHALL NOT be collapsed into spaces

#### Scenario: Multi-line prompt is displayed across multiple lines `[SC-2026-12-14_10-49-28-13]`
- **WHEN** a backward card is shown whose prompt side is a multi-line `:definition`
- **THEN** the prompt SHALL be displayed with each of its lines on its own display line

### Requirement: Examples, notes, and analogy use distinct faces
When the answer is revealed, `:examples`, `:notes`, and `:analogy` SHALL each be rendered with a distinct, customizable face for visual distinction.

#### Scenario: Examples use a dedicated face `[SC-2026-09-12_22-02-42-01]`
- **WHEN** the answer is revealed and the item has `:examples`
- **THEN** the examples content SHALL be displayed under a heading "Examples"
- **AND** the examples text SHALL use the `total-recall-train-examples-face`

#### Scenario: Notes use a dedicated face `[SC-2026-09-12_22-02-42-02]`
- **WHEN** the answer is revealed and the item has `:notes`
- **THEN** the notes content SHALL be displayed under a heading "Notes"
- **AND** the notes text SHALL use the `total-recall-train-notes-face`

#### Scenario: Analogy uses a dedicated face `[SC-2026-09-12_22-02-42-03]`
- **WHEN** the answer is revealed and the item has `:analogy`
- **THEN** the analogy content SHALL be displayed under a heading "Analogy"
- **AND** the analogy text SHALL use the `total-recall-train-analogy-face`

#### Scenario: Multi-line notes are displayed across multiple lines `[SC-2026-12-14_10-49-28-14]`
- **WHEN** the answer is revealed and the item's `:notes` spans multiple lines
- **THEN** each line SHALL appear on its own display line
- **AND** the complete multi-line notes text SHALL use the `total-recall-train-notes-face`

#### Scenario: Missing fields are omitted `[SC-2026-09-12_22-02-42-04]`
- **WHEN** the answer is revealed and the item has nil `:examples`
- **THEN** no "Examples" heading SHALL be displayed
- **AND** the examples section SHALL be skipped entirely

### Requirement: User can edit the current item from the training buffer

The training buffer SHALL provide an `E` keybinding (uppercase) to open an edit buffer when the answer is revealed. The edit buffer SHALL display the current item's editable fields in `key:: value` format (the same format used by the capture template). The user SHALL be able to commit changes or cancel.

Editable fields: `term`, `definition`, `tags`, `depth`, `examples`, `notes`, `analogy`.

#### Scenario: Edit is available when answer is revealed [SC-2026-09-19_12-33-15-01]

- **WHEN** the answer is revealed and the user presses `E`
- **THEN** an edit buffer SHALL open displaying the current item's fields in `key:: value` format
- **AND** the buffer SHALL contain term::, definition::, tags::, depth::, examples::, notes::, analogy:: with current values pre-filled

#### Scenario: Edit is disabled when answer is hidden [SC-2026-09-19_12-33-15-02]

- **WHEN** the answer is hidden and the user presses `E`
- **THEN** nothing SHALL happen (the keybinding has no effect)

#### Scenario: Commit persists changes [SC-2026-09-19_12-33-15-03]

- **WHEN** the user modifies a field (e.g., `definition::`) in the edit buffer and presses `C-c C-c`
- **THEN** the item's definition SHALL be updated in storage to the new value
- **AND** the item's `:modified` timestamp SHALL be updated
- **AND** the edit buffer SHALL close
- **AND** the training buffer SHALL show the updated data

#### Scenario: Commit does not modify schedule [SC-2026-09-19_12-33-15-04]

- **WHEN** the user edits an item's content and presses `C-c C-c`
- **THEN** the schedule records for that item (both forward and backward) SHALL be unchanged
- **AND** the schedule data (interval, ease-factor, repetitions, next-review, last-review, lapses) SHALL remain as before the edit

#### Scenario: Commit preserves id and created timestamp [SC-2026-09-19_12-33-15-05]

- **WHEN** the user presses `C-c C-c` after editing
- **THEN** the item's `:id` SHALL equal the original item's `:id`
- **AND** the item's `:created` SHALL equal the original item's `:created`

#### Scenario: Cancel discards changes [SC-2026-09-19_12-33-15-06]

- **WHEN** the user modifies the edit buffer and presses `C-c C-k`
- **THEN** the edit buffer SHALL close
- **AND** the item in storage SHALL be unchanged
- **AND** the training buffer SHALL return with the original data intact

#### Scenario: Term or definition cannot be empty [SC-2026-09-19_12-33-15-07]

- **WHEN** the user clears the `term::` or `definition::` field and presses `C-c C-c`
- **THEN** the commit SHALL signal an error
- **AND** the edit buffer SHALL remain open for correction

#### Scenario: Edited item is immediately updated in the training display [SC-2026-09-19_12-33-15-08]

- **WHEN** the user commits an edit
- **THEN** the training buffer SHALL be re-rendered with the updated field values
- **AND** the current card position and session progress SHALL be preserved

#### Scenario: Multi-line values round-trip through prefill and parse `[SC-2026-12-14_10-49-28-15]`

- **WHEN** an item has a `:definition`, `:notes`, or `:analogy` containing line breaks
- **THEN** the edit buffer SHALL show the value starting on the `key::` line, with its remaining lines as continuation lines
- **AND** committing the unchanged buffer SHALL store a value identical to the original, line breaks included
- **AND** re-opening the edit buffer after that commit SHALL show the same multi-line value again
