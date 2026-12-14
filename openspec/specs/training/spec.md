# Training Specification

## Purpose

Provides an interactive training session within Emacs where users review memorization items through spaced repetition, with dual-direction recall (term→definition and definition→term tracked independently) and binary grading.

## Requirements

### Requirement: User can start a training session
The system SHALL provide an interactive command `total-recall-train` that prompts the user for a direction and an optional tag filter before starting the session.

#### Scenario: Start training prompts for direction `[SC-2026-09-09_18-29-07-22]`
- **WHEN** `M-x total-recall-train` is invoked
- **THEN** the user SHALL be prompted to choose a direction: `"forward"`, `"backward"`, or `"both"`

#### Scenario: Start training prompts for optional tag `[SC-2026-09-09_18-29-07-23]`
- **WHEN** the user has selected a direction
- **THEN** the user SHALL be prompted for an optional tag (keyword symbol)
- **AND** when the user provides a tag, only items with that tag SHALL be included in the session
- **AND** when the user skips the tag, all due items SHALL be included

### Requirement: Training buffer shows the current card
The training session SHALL display cards in a dedicated buffer using `total-recall-train-mode`.

#### Scenario: Buffer displays current card prompt `[SC-2026-09-09_18-29-07-24]`
- **WHEN** the training buffer opens with the first card
- **THEN** the buffer SHALL display the card's prompt side (term for forward, definition for backward)
- **AND** the answer side SHALL be hidden

#### Scenario: Buffer shows progress `[SC-2026-09-09_18-29-07-25]`
- **WHEN** the training buffer displays a card
- **THEN** the buffer SHALL show the current position (e.g., "3/20")
- **AND** the buffer SHALL show the total number of cards in the session

#### Scenario: Buffer shows grading hint `[SC-2026-09-09_18-29-07-26]`
- **WHEN** the training buffer displays a card
- **THEN** the buffer SHALL show the keybinding hint "SPC to reveal | w wrong | c correct"
- **AND** the grading keys SHALL be disabled until the answer is revealed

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

### Requirement: User can grade a card as correct or wrong
The system SHALL accept binary grading via keybindings: `c` for correct, `w` for wrong.

#### Scenario: Grade correct advances the card's schedule `[SC-2026-09-09_18-29-07-28]`
- **WHEN** the user presses `c` after revealing the answer
- **THEN** `total-recall-sched--sm2-grade` SHALL be called with quality 5 on the current card's schedule
- **AND** the updated schedule SHALL be persisted

#### Scenario: Grade wrong resets the card's schedule `[SC-2026-09-09_18-29-07-29]`
- **WHEN** the user presses `w` after revealing the answer
- **THEN** `total-recall-sched--sm2-grade` SHALL be called with quality 0 on the current card's schedule
- **AND** the updated schedule SHALL be persisted

#### Scenario: Grade wrong re-queues the card at end of session `[SC-2026-09-09_18-29-07-30]`
- **WHEN** the user presses `w` after revealing the answer
- **THEN** the card SHALL be placed back at the end of the session queue
- **AND** the card SHALL appear again after all remaining cards have been graded
- **AND** the summary at session end SHALL reflect only the final grade for that card

#### Scenario: Grading advances to the next card `[SC-2026-09-09_18-29-07-31]`
- **WHEN** any grade is given
- **THEN** the buffer SHALL advance to the next card in the queue
- **AND** the new card's prompt SHALL be displayed with the answer hidden

#### Scenario: Grading a card before reveal is disabled `[SC-2026-09-09_18-29-07-32]`
- **WHEN** the answer is hidden
- **THEN** pressing `c` or `w` SHALL have no effect

### Requirement: Session ends when all cards are graded
The training session SHALL finish when every card in the queue has been graded.

#### Scenario: Session completion shows summary `[SC-2026-09-09_18-29-07-33]`
- **WHEN** the last card in the queue is graded
- **THEN** the buffer SHALL display a summary with count of correct and wrong answers
- **AND** the buffer SHALL prompt to close it (e.g., "Press q to close")

#### Scenario: User can quit the session early `[SC-2026-09-09_18-29-07-34]`
- **WHEN** the user presses `q` at any point during the session
- **THEN** the training buffer SHALL close
- **AND** any schedule updates already made SHALL be persisted

### Requirement: "Both" mode creates two independent queue entries
When the user selects "both" as the direction, each due item SHALL appear twice in the queue — once as forward (term→definition) and once as backward (definition→term) — each with its own schedule track.

#### Scenario: Both mode queues forward and backward for each due item `[SC-2026-09-09_18-29-07-35]`
- **WHEN** the user selects "both" and 3 items are due
- **THEN** the queue SHALL contain 6 entries
- **AND** grading the forward entry SHALL update only the forward schedule
- **AND** grading the backward entry SHALL update only the backward schedule

#### Scenario: Both mode respects independent due dates `[SC-2026-09-09_18-29-07-36]`
- **WHEN** an item's forward schedule is due but its backward schedule is not
- **THEN** "both" mode SHALL include only the forward entry for that item

### Requirement: Queue is shuffled before the session starts
The session queue SHALL be randomly shuffled before entering the training buffer, regardless of direction mode.

#### Scenario: Queue is shuffled at session start `[SC-2026-09-09_18-29-07-37]`
- **WHEN** the session queue is built
- **THEN** the order of items in the queue SHALL be randomized
- **AND** an item's position in the queue SHALL not correspond to its due-date order or database insertion order

#### Scenario: Both-mode queue preserves shuffle across directions `[SC-2026-09-09_18-29-07-38]`
- **WHEN** "both" mode produces 6 entries (3 items × 2 directions)
- **THEN** the 6 entries SHALL be shuffled as a single flat list
- **AND** forward and backward entries for the same item SHALL not be adjacent (except by chance)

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