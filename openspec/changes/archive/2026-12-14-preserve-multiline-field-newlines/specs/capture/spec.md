## MODIFIED Requirements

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

## ADDED Requirements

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
