;;; test-capture.el --- Tests for total-recall-capture  -*- lexical-binding: t; -*-

(require 'ert)
(require 'total-recall-capture)
(require 'total-recall-storage)
(require 'total-recall-tags)

;; org-capture is not always loaded in batch mode; declare the variable
;; so the registration tests can bind it locally.
(defvar org-capture-templates)

(ert-deftest test-capture-init-returns-function ()
  "total-recall-capture-init returns a function (closure)."
  (let* ((adapter (total-recall-storage-init nil))
         (fn (total-recall-capture-init adapter :register nil)))
    (should (functionp fn))))

(ert-deftest test-capture-init-commits-when-called ()
  "The returned function commits buffer content when called with a string."
  (let* ((adapter (total-recall-storage-init nil))
         (capture (total-recall-capture-init adapter :register nil))
         (id (funcall capture "term:: foo\ndefinition:: bar"))
         (loaded (funcall (plist-get adapter :load-item) id)))
    (should (stringp id))
    (should loaded)
    (should (equal (funcall loaded 'get :term) "foo"))))

;; ---------------------------------------------------------------------------
;; 2.1 Basic field parsing
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-parse-basic-fields ()
  "Parse basic term:: and definition:: fields."
  (let ((input "term:: voracious\ndefinition:: extremely hungry"))
    (should (equal (total-recall-capture--parse input)
                   '(:term "voracious" :definition "extremely hungry")))))

(ert-deftest test-capture-parse-comments-ignored ()
  "Comment lines (;;) are stripped before parsing."
  (let ((input ";; this is a comment\nterm:: foo"))
    (should (equal (total-recall-capture--parse input)
                   '(:term "foo")))))

(ert-deftest test-capture-parse-continuation-lines ()
  "Continuation lines are joined to the previous value with a newline.

Covers [SC-2026-12-14_10-49-28-03]."
  (let ((input "definition:: a long\ndefinition that continues"))
    (should (equal (total-recall-capture--parse input)
                   '(:definition "a long\ndefinition that continues")))))

;; ---------------------------------------------------------------------------
;; 1.2 — Content fields preserve interior line breaks
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-parse-definition-preserves-line-breaks ()
  "A :definition keeps its interior line breaks.

Covers [SC-2026-12-14_10-49-28-02]."
  (let ((input "definition:: line one\nline two"))
    (should (equal (total-recall-capture--parse input)
                   '(:definition "line one\nline two")))))

(ert-deftest test-capture-parse-notes-preserve-line-breaks ()
  "A :notes field keeps its interior line breaks.

Covers [SC-2026-12-14_10-49-28-04]."
  (let ((input "notes:: 1. open the file\n2. read the header"))
    (should (equal (total-recall-capture--parse input)
                   '(:notes "1. open the file\n2. read the header")))))

(ert-deftest test-capture-parse-analogy-preserves-line-breaks ()
  "An :analogy keeps its interior line breaks.

Covers [SC-2026-12-14_10-49-28-05]."
  (let ((input "analogy:: like a post office\nit routes and delivers"))
    (should (equal (total-recall-capture--parse input)
                   '(:analogy "like a post office\nit routes and delivers")))))

(ert-deftest test-capture-parse-prerequisites-preserve-line-breaks ()
  "A :prerequisites field keeps its interior line breaks.

Covers [SC-2026-12-14_10-49-28-06]."
  (let ((input "prerequisites:: basic algebra\nbasic statistics"))
    (should (equal (total-recall-capture--parse input)
                   '(:prerequisites "basic algebra\nbasic statistics")))))

(ert-deftest test-capture-parse-continuation-preserves-indentation ()
  "An indented continuation line keeps its indentation.

Covers [SC-2026-12-14_10-49-28-01]."
  (let ((input "definition:: line one\n    indented line two"))
    (should (equal (total-recall-capture--parse input)
                   '(:definition "line one\n    indented line two")))))

(ert-deftest test-capture-parse-content-field-trims-edges ()
  "Leading and trailing whitespace is trimmed; interior breaks stay.

Covers [SC-2026-12-14_10-49-28-07]."
  (let ((input "definition:: \nline one\nline two\n"))
    (should (equal (total-recall-capture--parse input)
                   '(:definition "line one\nline two")))))

;; ---------------------------------------------------------------------------
;; 1.3 — Single-line fields are still collapsed
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-parse-term-collapses-newlines ()
  "A :term collapses interior line breaks into one space.

Covers [SC-2026-12-14_10-49-28-08]."
  (let ((input "term:: two\nlines"))
    (should (equal (total-recall-capture--parse input)
                   '(:term "two lines")))))

(ert-deftest test-capture-parse-source-lang-collapses-newlines ()
  "A :source-lang collapses interior line breaks into one space.

Covers [SC-2026-12-14_10-49-28-09]."
  (let ((input "source-lang:: en\nus"))
    (should (equal (total-recall-capture--parse input)
                   '(:source-lang "en us")))))

(ert-deftest test-capture-parse-target-lang-collapses-newlines ()
  "A :target-lang collapses interior line breaks into one space."
  (let ((input "target-lang:: de\nutsch"))
    (should (equal (total-recall-capture--parse input)
                   '(:target-lang "de utsch")))))

(ert-deftest test-capture-parse-part-of-speech-collapses-newlines ()
  "A :part-of-speech collapses interior line breaks into one space.

Covers [SC-2026-12-14_10-49-28-10]."
  (let ((input "part-of-speech:: noun\nphrase"))
    (should (equal (total-recall-capture--parse input)
                   '(:part-of-speech "noun phrase")))))

(ert-deftest test-capture-parse-blank-fields-omitted ()
  "Empty fields are omitted from the result plist."
  (let ((input "notes::\nterm:: foo"))
    (should (equal (total-recall-capture--parse input)
                   '(:term "foo")))))

(ert-deftest test-capture-parse-empty-buffer ()
  "Empty or comment-only buffer returns nil."
  (should (equal (total-recall-capture--parse "") nil))
  (should (equal (total-recall-capture--parse ";; just a comment") nil))
  (should (equal (total-recall-capture--parse "  ;; indented comment\n;; another") nil)))

;; ---------------------------------------------------------------------------
;; 2.2 Tag parsing
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-parse-tags ()
  "Tags:: value parses space-separated :keyword tokens into symbol list."
  (let ((input "tags:: :vocabulary :german"))
    (should (equal (total-recall-capture--parse input)
                   '(:tags (:vocabulary :german))))))

;; ---------------------------------------------------------------------------
;; 2.3 Numeric parsing
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-parse-depth ()
  "Depth:: value parses to an integer."
  (let ((input "depth:: 5"))
    (should (equal (total-recall-capture--parse input)
                   '(:depth 5)))))

;; ---------------------------------------------------------------------------
;; 2.4 Example parsing
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-parse-example-single ()
  "Parse a single example with no props."
  (let ((input "examples::\n  - \"simple text\""))
    (should (equal (total-recall-capture--parse input)
                   '(:examples (("simple text" . ())))))))

(ert-deftest test-capture-parse-example-props ()
  "Parse an example with key-value props."
  (let ((input "examples::\n  - \"In Python\" :lang Python :version 2"))
    (should (equal (total-recall-capture--parse input)
                   '(:examples (("In Python" . (:lang "Python" :version "2"))))))))

(ert-deftest test-capture-parse-example-multi-line ()
  "Parse a multi-line example preserving line breaks."
  (let ((input "examples::\n  - \"\nclass A:\n    a: int = 20\" :lang Python"))
    (should (equal (total-recall-capture--parse input)
                   '(:examples (("\nclass A:\n    a: int = 20" . (:lang "Python"))))))))

(ert-deftest test-capture-parse-example-unquoted ()
  "Parse an unquoted bullet as example with no props.

Covers [SC-2026-09-13_08-01-06-04]."
  (let ((input "examples::\n  - просто текст"))
    (should (equal (total-recall-capture--parse input)
                   '(:examples (("просто текст" . ())))))))

(ert-deftest test-capture-parse-example-mixed-quoted-unquoted ()
  "Parse a mix of quoted and unquoted bullets correctly.

Covers [SC-2026-09-13_08-01-06-01] and [SC-2026-09-13_08-01-06-04] combined."
  (let ((input "examples::\n  - \"quoted text\" :lang ru\n  - bare text without quotes"))
    (should (equal (total-recall-capture--parse input)
                   '(:examples (("quoted text" . (:lang "ru"))
                                ("bare text without quotes" . ())))))))

;; ---------------------------------------------------------------------------
;; 3.1 Commit function
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-commit-saves-item ()
  "Commit parses buffer, creates item, saves via adapter, returns id.

Covers [SC-2026-09-12_19-38-38-01] and [SC-2026-09-12_19-38-38-02]:
schedule entries for both directions exist after commit."
  (let* ((adapter (total-recall-storage-init nil))
         (input "term:: dependency injection\ndefinition:: passing dependencies as function arguments\ntags:: :software :design-patterns\ndepth:: 4")
         (id (total-recall-capture--commit adapter input))
         (loaded (funcall (plist-get adapter :load-item) id))
         (fwd-sched (funcall (plist-get adapter :load-schedule) id "forward"))
         (bwd-sched (funcall (plist-get adapter :load-schedule) id "backward")))
    (should (stringp id))
    (should loaded)
    (should (equal (funcall loaded 'get :term) "dependency injection"))
    (should (equal (funcall loaded 'get :definition)
                   "passing dependencies as function arguments"))
    (should (equal (funcall loaded 'get :tags) '(:software :design-patterns)))
    (should (equal (funcall loaded 'get :depth) 4))
    ;; [SC-2026-09-12_19-38-38-02] — forward and backward schedule exist
    (should fwd-sched)
    (should (funcall fwd-sched 'get :next-review))
    (should (string-match-p "\\`[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}T[0-9]\\{2\\}:[0-9]\\{2\\}:[0-9]\\{2\\}"
                            (funcall fwd-sched 'get :next-review)))
    (should bwd-sched)
    (should (funcall bwd-sched 'get :next-review))
    (should (string-match-p "\\`[0-9]\\{4\\}-[0-9]\\{2\\}-[0-9]\\{2\\}T[0-9]\\{2\\}:[0-9]\\{2\\}:[0-9]\\{2\\}"
                            (funcall bwd-sched 'get :next-review)))))

;; ---------------------------------------------------------------------------
;; 3.1 — Multi-line content survives capture and persistence
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-commit-preserves-multiline-definition ()
  "A committed multi-line definition survives the storage round-trip.

Covers [SC-2026-12-14_10-49-28-11]."
  (let* ((adapter (total-recall-storage-init nil))
         (input "term:: line oriented\ndefinition:: line one\nline two")
         (id (total-recall-capture--commit adapter input))
         (loaded (funcall (plist-get adapter :load-item) id)))
    (should (stringp id))
    (should loaded)
    (should (equal (funcall loaded 'get :definition) "line one\nline two"))))

;; ---------------------------------------------------------------------------
;; 3.2 Factory and registration
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-init-registers-template ()
  "Init with default :register adds an org-capture template entry."
  (let* ((adapter (total-recall-storage-init nil))
         (org-capture-templates nil)
         (fn (total-recall-capture-init adapter)))
    (should (functionp fn))
    (should (= (length org-capture-templates) 1))
    (let ((entry (car org-capture-templates)))
      (should (equal (nth 0 entry) "r"))
      (should (string-match "Recall" (nth 1 entry)))
      (should (equal (nth 2 entry) 'plain)))))

(ert-deftest test-capture-init-no-register ()
  "Init with :register nil skips template registration."
  (let* ((adapter (total-recall-storage-init nil))
         (org-capture-templates nil)
         (fn (total-recall-capture-init adapter :register nil)))
    (should (functionp fn))
    (should (equal org-capture-templates nil))))

;; ---------------------------------------------------------------------------
;; 3.3 Before-finalize end-to-end flow
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-before-finalize-saves-item ()
  "The :before-finalize hook in the template commits buffer content."
  (let* ((adapter (total-recall-storage-init nil))
         (org-capture-templates nil)
         (_ (total-recall-capture-init adapter))
         (entry (car org-capture-templates))
         (before-finalize (plist-get (nthcdr 5 entry) :before-finalize))
         (input "term:: dependency injection\ndefinition:: passing dependencies as function arguments\ntags:: :software :design-patterns\ndepth:: 4"))
    (should (functionp before-finalize))
    ;; Simulate a capture buffer with the input content
    (with-temp-buffer
      (insert input)
      (funcall before-finalize))
    ;; Verify item was saved — the buffer is killed, but the item
    ;; should be in the database.  We can't use :load-item since we
    ;; don't know the id, so query all and check the first item.
    (let ((ids (funcall (plist-get adapter :query-all))))
      (should (= (length ids) 1))
      (let ((loaded (funcall (plist-get adapter :load-item) (car ids))))
        (should loaded)
        (should (equal (funcall loaded 'get :term) "dependency injection"))
        (should (equal (funcall loaded 'get :definition)
                       "passing dependencies as function arguments"))
        (should (equal (funcall loaded 'get :tags) '(:software :design-patterns)))
        (should (equal (funcall loaded 'get :depth) 4))))))

;; ---------------------------------------------------------------------------
;; 4.1 End-to-end full cycle
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-e2e-full-cycle ()
  "End-to-end: init storage, init capture, full capture cycle with all
fields, load item back and verify everything including tags and examples."
  (let* ((adapter (total-recall-storage-init nil))
         (capture (total-recall-capture-init adapter :register nil))
         (input "term:: dependency injection
definition:: passing dependencies as function arguments
tags:: :software :design-patterns
depth:: 4
examples::
  - \"In Python: inject via args\" :lang Python
  - \"In Java: constructor injection\" :lang Java
notes:: a fundamental concept
analogy:: like a power outlet")
         (id (funcall capture input))
         (loaded (funcall (plist-get adapter :load-item) id)))
    (should (stringp id))
    (should loaded)
    (should (equal (funcall loaded 'get :term) "dependency injection"))
    (should (equal (funcall loaded 'get :definition)
                   "passing dependencies as function arguments"))
    (should (equal (funcall loaded 'get :tags) '(:software :design-patterns)))
    (should (equal (funcall loaded 'get :depth) 4))
    (should (equal (funcall loaded 'get :examples)
                   '(("In Python: inject via args" . (:lang "Python"))
                     ("In Java: constructor injection" . (:lang "Java")))))
    (should (equal (funcall loaded 'get :notes) "a fundamental concept"))
    (should (equal (funcall loaded 'get :analogy) "like a power outlet"))))

;; ---------------------------------------------------------------------------
;; 4.3 Template correctness — :before-finalize must not kill the buffer
;; ---------------------------------------------------------------------------

(ert-deftest test-capture-before-finalize-does-not-kill-buffer ()
  "The :before-finalize function commits the buffer but does not kill it.
Killing is handled by :kill-buffer t on the template, not by the hook.
If :before-finalize kills the buffer, org-capture-finalize will crash
because it tries to restore window configuration on a dead buffer."
  (let* ((adapter (total-recall-storage-init nil))
         (org-capture-templates nil)
         (_ (total-recall-capture-init adapter))
         (entry (car org-capture-templates))
         (before-finalize (plist-get (nthcdr 5 entry) :before-finalize))
         (input "term:: test\ndefinition:: test"))
    (should (functionp before-finalize))
    (let ((buf (generate-new-buffer " *test-capture-before-finalize*")))
      (with-current-buffer buf
        (insert input)
        (funcall before-finalize))
      ;; The buffer should still be alive — :before-finalize must not kill it
      (should (buffer-live-p buf))
      (kill-buffer buf))
    ;; Verify item was still saved despite not killing the buffer
    (let ((ids (funcall (plist-get adapter :query-all))))
      (should (= (length ids) 1))
      (let ((loaded (funcall (plist-get adapter :load-item) (car ids))))
        (should (equal (funcall loaded 'get :term) "test"))))))

(ert-deftest test-capture-template-target-file-exists ()
  "After init, the template's target file exists so org-capture
doesn't prompt for a filename interactively."
  (let* ((adapter (total-recall-storage-init nil))
         (org-capture-templates nil)
         (target-file "/tmp/recall-capture.txt"))
    ;; Clean up before test
    (when (file-exists-p target-file)
      (delete-file target-file))
    (total-recall-capture-init adapter)
    ;; File should have been created
    (should (file-exists-p target-file))))

(provide 'test-capture)
;;; test-capture.el ends here