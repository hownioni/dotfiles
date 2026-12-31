;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
;; (setq user-full-name "John Doe"
;;       user-mail-address "john@doe.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
(setq doom-font (font-spec :family "Fira Code")
     doom-variable-pitch-font (font-spec :family "Fira Sans"))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
(setq doom-theme 'doom-one)
;; Specify both a dark and light theme, like so and Doom will choose which one
;; to load based on your system light/dark setting:
;;
;;   (setq doom-theme '(doom-one   . doom-one-light))   ; (DARK . LIGHT)
;;
;; If you want more pro-active theme switching based on OS light/dark mode, look
;; up the `auto-dark' package.

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `with-eval-after-load' block, otherwise Doom's defaults may override your
;; settings. E.g.
;;
;;   (with-eval-after-load 'PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look them up).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.

(after! org-modern
  (setq org-modern-star 'replace)
  (setq org-modern-cycle-stars t)
  (setq org-modern-keyword nil
        org-modern-block-name nil
        org-modern-block-fringe nil
        org-modern-progress nil
        org-modern-timestamp nil
        org-modern-table nil
        org-modern-priority nil
        org-modern-list nil
        org-modern-checkbox nil
        org-modern-horizontal-rule nil
        org-modern-todo nil
        org-modern-tag nil
        org-modern-footnote nil
        org-modern-internal-target nil
        org-modern-radio-target nil))

(add-to-list 'auto-mode-alist '("\\.journal\\'" . ledger-mode))

(after! ledger-mode
  (setq ledger-binary-path "hledger"
        ledger-mode-should-check-version nil    ; the check expects ledger's --version output
        ledger-default-date-format ledger-iso-date-format
        ;; hledger rejects these ledger-only flags:
        ledger-report-links-in-register nil     ; --prepend-format
        ledger-report-auto-width nil            ; --columns
        ledger-report-native-highlighting-arguments '("--color=always")
        ledger-reports
        '(("bal"     "%(binary) -f %(ledger-file) bal")
          ("reg"     "%(binary) -f %(ledger-file) reg")
          ("payee"   "%(binary) -f %(ledger-file) reg payee:%(payee)")
          ("account" "%(binary) -f %(ledger-file) reg %(account)")))

  ;; Files in $LEDGER_FILE's directory: run reports on the master journal and
  ;; complete accounts from its sibling accounts.journal.
  (add-hook! 'ledger-mode-hook
    (defun +ledger-use-ledger-file-h ()
      (when-let* ((master (getenv "LEDGER_FILE"))
                  (master (expand-file-name master))
                  ((file-exists-p master))
                  (file buffer-file-name)
                  ((file-in-directory-p file (file-name-directory master))))
        (setq-local ledger-master-file master)
        (let ((accounts (expand-file-name "accounts.journal"
                                          (file-name-directory master))))
          (when (file-exists-p accounts)
            (setq-local ledger-accounts-file accounts)))))))

;; flycheck-ledger runs the ledger binary; use the hledger checker instead.
(use-package! flycheck-hledger
  :after (flycheck ledger-mode))

;; Quitar cuando se fusione https://github.com/abrochard/mermaid-mode/pull/53
(after! mermaid-mode
  (define-advice mermaid--make-browser-string (:filter-return (url) current-format)
    (string-replace "https://mermaid-js.github.io/mermaid-live-editor/#/edit/"
                    "https://mermaid.live/edit#base64:" url)))

(load! "coorgan")
(load! "politics" "~/Documents/Politics" t)
