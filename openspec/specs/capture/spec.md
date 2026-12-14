# Capture Specification

## Purpose

Provides an interactive, template-driven way for users to create memorization items within Emacs using org-capture, with structured field editing and automatic persistence to the storage adapter.

## Requirements

### Requirement: Capture is invoked via org-capture
The system SHALL register an org-capture template so that entering `M-x org-capture` (or the user's capture keybinding) offers a Total Recall entry.

#### Scenario: Org-capture template is registered
- **WHEN** `total-recall-capture-init` is called with an adapter
- **THEN** `org-capture-templates` SHALL contain an entry with key "r" and description matching "Recall"

#### Scenario: User can disable auto-registration
- **WHEN** `total-recall-capture-init` is called with `:register nil`
- **THEN** the org-capture template SHALL NOT be registered

### Requirement: Capture buffer shows a structured form
The capture buffer SHALL display a set of fields with commented instructions, so the user knows what to fill in and an LLM can interpret the format.

#### Scenario: Buffer contains term and definition fields
- **WHEN** the capture template opens
- **THEN** the buffer SHALL contain `term::` and `definition::` lines

#### Scenario: Buffer contains optional fields
- **WHEN** the capture template opens
- **THEN** the buffer SHALL contain optional fields: `tags::`, `depth::`, `examples::`, `notes::`, `analogy::`, `source-lang::`, `target-lang::`, `part-of-speech::`, `prerequisites::`

#### Scenario: Buffer contains comments
- **WHEN** the capture template opens
- **THEN** the buffer SHALL contain `;;`-prefixed comment lines providing field-level instructions

### Requirement: Parser converts buffer text to an item plist
The system SHALL provide a parser function that converts capture buffer text into a plist suitable for `total-recall-make-item`.

#### Scenario: Parse basic fields
- **WHEN** the buffer contains `term:: voracious\n definition:: extremely hungry`
- **THEN** the parser SHALL return `(:term "voracious" :definition "extremely hungry")`

#### Scenario: Comment lines are ignored
- **WHEN** the buffer contains `;; this is a comment. Format: <key>:: <content>, like term:: bar\n term:: foo`
- **THEN** the parser SHALL return a plist with `:term "foo"` and no `:comment` key

#### Scenario: Continuation lines are joined
- **WHEN** the buffer contains `definition:: a long\ndefinition that continues`
- **THEN** the parser SHALL return `:definition "a long\ndefinition that continues"`

#### Scenario: Continuation lines preserve their indentation after the first line `[SC-2026-12-14_10-49-28-01]`
- **WHEN** the buffer contains `definition:: line one\n    indented line two`
- **THEN** the parser SHALL return `:definition "line one\n    indented line two"`

#### Scenario: Tags parse to symbol list
- **WHEN** the buffer contains `tags:: :vocabulary :german`
- **THEN** the parser SHALL return `:tags (:vocabulary :german)`

#### Scenario: Depth parses to integer
- **WHEN** the buffer contains `depth:: 5`
- **THEN** the parser SHALL return `:depth 5`

#### Scenario: Blank fields are omitted
- **WHEN** the buffer contains `notes::\n` (empty)
- **THEN** the parser SHALL omit `:notes` from the plist

#### Scenario: Empty buffer returns nil
- **WHEN** the buffer contains only comments and whitespace
- **THEN** the parser SHALL return nil

### Requirement: Multi-line content fields preserve line breaks
The parser SHALL preserve interior line breaks in the content fields `:definition`, `:notes`, `:analogy`, and `:prerequisites`. Only leading and trailing whitespace of the field value SHALL be removed; line breaks between content lines SHALL NOT be collapsed into spaces.

#### Scenario: Definition keeps its line breaks `[SC-2026-12-14_10-49-28-02]`
- **WHEN** the buffer contains `definition:: line one\nline two`
- **THEN** the parser SHALL return `:definition "line one\nline two"`

#### Scenario: Definition keeps the line breaks of a continuation line `[SC-2026-12-14_10-49-28-03]`
- **WHEN** the buffer contains `definition:: line one` followed by a line `line two` with no `key::` prefix
- **THEN** the parser SHALL return `:definition "line one\nline two"`

#### Scenario: Notes keep their line breaks `[SC-2026-12-14_10-49-28-04]`
- **WHEN** the buffer contains `notes:: 1. open the file\n2. read the header`
- **THEN** the parser SHALL return `:notes "1. open the file\n2. read the header"`

#### Scenario: Analogy keeps its line breaks `[SC-2026-12-14_10-49-28-05]`
- **WHEN** the buffer contains `analogy:: like a post office\nit routes and delivers`
- **THEN** the parser SHALL return `:analogy "like a post office\nit routes and delivers"`

#### Scenario: Prerequisites keep their line breaks `[SC-2026-12-14_10-49-28-06]`
- **WHEN** the buffer contains `prerequisites:: basic algebra\nbasic statistics`
- **THEN** the parser SHALL return `:prerequisites "basic algebra\nbasic statistics"`

#### Scenario: Leading and trailing whitespace is still trimmed `[SC-2026-12-14_10-49-28-07]`
- **WHEN** the buffer contains `definition:: \nline one\nline two\n`
- **THEN** the parser SHALL return `:definition "line one\nline two"`

### Requirement: Single-line fields remain collapsed
The parser SHALL collapse interior line breaks into a single space for the single-line fields `:term`, `:source-lang`, `:target-lang`, and `:part-of-speech`.

#### Scenario: Term is collapsed to one line `[SC-2026-12-14_10-49-28-08]`
- **WHEN** the buffer contains `term:: two\nlines`
- **THEN** the parser SHALL return `:term "two lines"`

#### Scenario: Language fields are collapsed to one line `[SC-2026-12-14_10-49-28-09]`
- **WHEN** the buffer contains `source-lang:: en\nus`
- **THEN** the parser SHALL return `:source-lang "en us"`

#### Scenario: Part of speech is collapsed to one line `[SC-2026-12-14_10-49-28-10]`
- **WHEN** the buffer contains `part-of-speech:: noun\nphrase`
- **THEN** the parser SHALL return `:part-of-speech "noun phrase"`

### Requirement: Committed multi-line content survives persistence
When a multi-line content field is captured, the stored item SHALL return the same multi-line value when loaded from storage.

#### Scenario: Captured definition round-trips through storage `[SC-2026-12-14_10-49-28-11]`
- **WHEN** a capture commit processes `definition:: line one` followed by a continuation line `line two`
- **THEN** the saved item SHALL have `:definition "line one\nline two"`
- **AND** loading the item from storage SHALL return `:definition "line one\nline two"`

### Requirement: Examples parse to cons cells
The examples field SHALL parse each bullet line into a cons cell `(text . props)`.

#### Scenario: Parse example with no props `[SC-2026-09-13_08-01-06-01]`
- **WHEN** the buffer contains `examples::\n  - "simple text"`
- **THEN** the parser SHALL return `:examples (("simple text" . ()))`

#### Scenario: Parse example with props `[SC-2026-09-13_08-01-06-02]`
- **WHEN** the buffer contains `examples::\n  - "In Python" :lang Python :version 2`
- **THEN** the parser SHALL return `:examples (("In Python" . (:lang "Python" :version "2")))`

#### Scenario: Multi-line example text preserves line breaks `[SC-2026-09-13_08-01-06-03]`
- **WHEN** the buffer contains `examples::\n  - "\nclass A:\n    a: int = 20" :lang Python`
- **THEN** the parser SHALL return `:examples (("\nclass A:\n    a: int = 20" . (:lang "Python")))`

#### Scenario: Unquoted bullet text is parsed as example with no props `[SC-2026-09-13_08-01-06-04]`
- **WHEN** the buffer contains `examples::\n  - просто текст`
- **THEN** the parser SHALL return `:examples (("просто текст" . ()))`

### Requirement: Commit parses, creates, saves, and initializes schedule
The commit function SHALL parse the buffer, create an item from the parsed data, persist it, and create initial schedule entries so the item is immediately due for review.

#### Scenario: Commit persists valid capture data
- **WHEN** the commit function processes a valid capture buffer
- **THEN** a new item SHALL be created from the parsed data and persisted
- **AND** the function SHALL return the new item's identifier

#### Scenario: Commit creates forward and backward schedule for new item
- **WHEN** the commit function processes a valid capture buffer
- **THEN** a forward schedule SHALL exist for the new item with `:next-review` set to now (immediately due)
- **AND** a backward schedule SHALL exist for the new item with `:next-review` set to now (immediately due)

#### Scenario: Commit with empty buffer does nothing
- **WHEN** the commit function processes an empty (or comment-only) buffer
- **THEN** it SHALL NOT save anything
- **AND** it SHALL signal an error or cancel the capture

### Requirement: Captured tags are persisted
When the user provides tags in the capture buffer, those tags SHALL be persisted alongside the item, retrievable through the tag interface.

#### Scenario: Tags are persisted from capture
- **WHEN** a capture has tags `:vocabulary :german`
- **THEN** the saved item SHALL have `:tags (:vocabulary :german)`
- **AND** the tags SHALL be queryable through the tag interface

### Requirement: Capture template is a `plain` org-capture type
The org-capture template SHALL use type `plain` to insert the form directly into a new buffer without wrapping it in an Org entry.

#### Scenario: Template type is plain
- **WHEN** the org-capture template is examined
- **THEN** its type SHALL be `plain`