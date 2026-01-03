;;; lualatex-multilingual.el --- LuaLaTeX export with Tibetan/Sanskrit support -*- lexical-binding: t -*-

;; Author: Carsten Paul <post@carstenpaul.de>
;; Maintainer: Carsten Paul <post@carstenpaul.de>
;; URL: https://github.com/carsten-paul-code/lualatex-multilingual
;; Version: 1.0.0
;; Package-Requires: ((emacs "27.1") (org "9.0"))
;; Keywords: tex, org, multilingual, tibetan, sanskrit

;; This file is not part of GNU Emacs.

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;;; Commentary:

;; LuaLaTeX export for Org-mode with automatic Tibetan and Sanskrit support.
;;
;; Features:
;; - Automatic Tibetan text detection and font wrapping
;; - Sanskrit/Devanagari block support
;; - Smart font detection (Noto, Kailasa, etc.)
;; - Build directory management for clean exports
;; - Custom #+BEGIN_TIBETAN and #+BEGIN_SANSKRIT blocks
;;
;; Installation:
;;   (add-to-list 'load-path "/path/to/lualatex-multilingual")
;;   (require 'lualatex-multilingual)
;;
;; Usage:
;;   M-x lualatex-multilingual-export-pdf
;;   M-x lualatex-multilingual-export-and-open
;;
;; Or use standard org export (C-c C-e l o) after setup.

;;; Code:

(require 'ox nil t)
(require 'ox-latex nil t)
(require 'cl-lib)

;; ============================================================================
;; CUSTOMIZATION
;; ============================================================================

(defgroup lualatex-multilingual nil
  "LuaLaTeX export with multilingual support."
  :group 'org-export
  :prefix "lualatex-ml-")

(defcustom lualatex-ml-tibetan-font nil
  "Override Tibetan font (nil for auto-detection)."
  :type '(choice (const :tag "Auto-detect" nil) string)
  :group 'lualatex-multilingual)

(defcustom lualatex-ml-sanskrit-font nil
  "Override Sanskrit/Devanagari font (nil for auto-detection)."
  :type '(choice (const :tag "Auto-detect" nil) string)
  :group 'lualatex-multilingual)

(defcustom lualatex-ml-prefer-noto t
  "Prefer Noto fonts over platform-specific alternatives."
  :type 'boolean
  :group 'lualatex-multilingual)

(defcustom lualatex-ml-auto-detect-tibetan t
  "Automatically detect and wrap Tibetan text."
  :type 'boolean
  :group 'lualatex-multilingual)

(defcustom lualatex-ml-enhanced-detection t
  "Use enhanced multi-pass Tibetan detection."
  :type 'boolean
  :group 'lualatex-multilingual)

(defcustom lualatex-ml-build-directory "latex-build"
  "Directory name for LaTeX intermediate files."
  :type 'string
  :group 'lualatex-multilingual)

(defcustom lualatex-ml-clean-intermediate t
  "Clean intermediate files after successful PDF generation."
  :type 'boolean
  :group 'lualatex-multilingual)

;; ============================================================================
;; FONT DETECTION
;; ============================================================================

(defun lualatex-ml--get-available-fonts (font-list)
  "Get list of available fonts from FONT-LIST."
  (let ((all-fonts (font-family-list))
        (available '()))
    (dolist (font font-list)
      (when (member font all-fonts)
        (push font available)))
    (nreverse available)))

(defun lualatex-ml--detect-tibetan-font ()
  "Detect best available Tibetan font."
  (or lualatex-ml-tibetan-font
      (let ((available (lualatex-ml--get-available-fonts
                        '("Noto Sans Tibetan" "Noto Serif Tibetan"
                          "Kailasa" "Microsoft Himalaya" "Tibetan Machine Uni"))))
        (cond
         ((and lualatex-ml-prefer-noto (member "Noto Sans Tibetan" available))
          "Noto Sans Tibetan")
         ((car available))
         ((eq system-type 'darwin) "Kailasa")
         ((eq system-type 'windows-nt) "Microsoft Himalaya")
         (t "Noto Sans Tibetan")))))

(defun lualatex-ml--detect-sanskrit-font ()
  "Detect best available Sanskrit/Devanagari font."
  (or lualatex-ml-sanskrit-font
      (let ((available (lualatex-ml--get-available-fonts
                        '("Noto Sans Devanagari" "Noto Serif Devanagari"
                          "Siddhanta" "Sanskrit 2003" "Devanagari MT"))))
        (or (car available) "Noto Sans Devanagari"))))

;; ============================================================================
;; CHARACTER DETECTION
;; ============================================================================

(defun lualatex-ml--tibetan-char-p (char)
  "Check if CHAR is a Tibetan character (U+0F00-U+0FFF)."
  (and (characterp char)
       (>= char #x0F00)
       (<= char #x0FFF)))

(defun lualatex-ml--devanagari-char-p (char)
  "Check if CHAR is a Devanagari character (U+0900-U+097F)."
  (and (characterp char)
       (>= char #x0900)
       (<= char #x097F)))

;; ============================================================================
;; LATEX CLASS
;; ============================================================================

(defun lualatex-ml--create-class ()
  "Create LaTeX class with multilingual font configuration."
  (let ((tibetan-font (lualatex-ml--detect-tibetan-font))
        (sanskrit-font (lualatex-ml--detect-sanskrit-font)))
    (format "\\documentclass[a4paper,11pt]{scrartcl}
\\usepackage{fontspec}
\\usepackage[a4paper,left=2.5cm,right=2.5cm,top=2.5cm,bottom=3.5cm]{geometry}

%%%% Page break fixes
\\widowpenalty=10000
\\clubpenalty=10000
\\raggedbottom

%%%% Main font
\\setmainfont{Times New Roman}[Ligatures=TeX]

%%%% Tibetan font
\\newfontfamily\\tibetanfont{%s}[Script=Tibetan,Scale=1.0%s]

%%%% Sanskrit/Devanagari font
\\newfontfamily\\sanskritfont{%s}[Script=Devanagari,Scale=1.0]

%%%% Commands
\\newcommand{\\tib}[1]{{\\tibetanfont #1}}
\\newcommand{\\skt}[1]{{\\sanskritfont #1}}
\\newcommand{\\term}[1]{\\textbf{#1}}

%%%% Environments
\\newenvironment{tibetantext}{\\tibetanfont}{}
\\newenvironment{sanskrittext}{\\sanskritfont}{}

%%%% Layout
\\setlength{\\parindent}{0pt}
\\setlength{\\parskip}{0.4em}

%%%% Essential packages
\\usepackage{xcolor}
\\usepackage{booktabs}
\\usepackage{array}
\\usepackage{longtable}

%%%% Hyperlinks
\\usepackage{hyperref}
\\hypersetup{hidelinks,unicode=true,pdfencoding=unicode}

[NO-DEFAULT-PACKAGES]
[NO-PACKAGES]
[EXTRA]"
            tibetan-font
            (if (member tibetan-font '("Noto Sans Tibetan" "Noto Serif Tibetan"))
                ",Renderer=HarfBuzz" "")
            sanskrit-font)))

(defun lualatex-ml--ensure-class-registered ()
  "Ensure the multilingual LaTeX class is registered."
  (require 'ox-latex)
  (let ((class-def (lualatex-ml--create-class)))
    ;; Remove existing if present
    (setq org-latex-classes
          (assoc-delete-all "multilingual" org-latex-classes))
    ;; Add fresh class
    (add-to-list 'org-latex-classes
                 `("multilingual"
                   ,class-def
                   ("\\section{%s}" . "\\section*{%s}")
                   ("\\subsection{%s}" . "\\subsection*{%s}")
                   ("\\subsubsection{%s}" . "\\subsubsection*{%s}")
                   ("\\paragraph{%s}" . "\\paragraph*{%s}")))))

;; ============================================================================
;; TIBETAN TEXT PROCESSING
;; ============================================================================

(defun lualatex-ml--process-tibetan (backend)
  "Process Tibetan text for LaTeX export."
  (when (and (eq backend 'latex)
             lualatex-ml-auto-detect-tibetan)
    (save-excursion
      (let ((wrapped 0))
        ;; Remove existing wrappers first
        (goto-char (point-min))
        (while (re-search-forward "@@latex:\\\\?tib{\\([^}]+\\)}@@" nil t)
          (replace-match (match-string 1) nil t))

        ;; Process Tibetan patterns
        (dolist (pattern '("[ༀ-࿿]+"
                          "[ༀ-࿿]+་[ༀ-࿿་]*"
                          "[ༀ-࿿][ༀ-࿿་།༎༏]*[ༀ-࿿]"))
          (goto-char (point-min))
          (while (re-search-forward pattern nil t)
            (let ((start (match-beginning 0))
                  (end (match-end 0))
                  (text (match-string 0)))
              ;; Skip if already wrapped or in special context
              (unless (or (save-excursion
                           (goto-char start)
                           (looking-back "\\\\tib{[^}]*" (max (point-min) (- (point) 200))))
                         (org-in-src-block-p)
                         (org-at-property-p)
                         (org-at-keyword-p))
                ;; Expand boundaries
                (goto-char start)
                (while (and (> start (point-min))
                           (save-excursion
                             (goto-char (1- start))
                             (looking-at "[ༀ-࿿་།༎༏༐༑༔]")))
                  (setq start (1- start)))
                (goto-char end)
                (while (and (< end (point-max))
                           (looking-at "[ༀ-࿿་།༎༏༐༑༔]"))
                  (setq end (1+ end)))
                ;; Trim whitespace
                (save-excursion
                  (goto-char end)
                  (skip-chars-backward " \t")
                  (setq end (point)))
                (save-excursion
                  (goto-char start)
                  (skip-chars-forward " \t")
                  (setq start (point)))
                ;; Wrap
                (let ((full-text (buffer-substring-no-properties start end)))
                  (when (string-match "[ༀ-࿿]" full-text)
                    (delete-region start end)
                    (insert (format "\\tib{%s}" full-text))
                    (cl-incf wrapped)))))))

        ;; Cleanup double wrapping
        (lualatex-ml--cleanup-wrapping)

        (when (> wrapped 0)
          (message "Wrapped %d Tibetan segments" wrapped))))))

(defun lualatex-ml--cleanup-wrapping ()
  "Clean up double-wrapped text."
  (save-excursion
    ;; Fix \tib{\tib{...}}
    (goto-char (point-min))
    (while (re-search-forward "\\\\tib{\\\\tib{\\([^}]+\\)}}" nil t)
      (replace-match "\\\\tib{\\1}" nil t))
    ;; Fix adjacent \tib{} blocks
    (goto-char (point-min))
    (while (re-search-forward "\\\\tib{\\([^}]+\\)}\\s-*\\\\tib{\\([^}]+\\)}" nil t)
      (replace-match (format "\\\\tib{%s %s}" (match-string 1) (match-string 2)) nil t))
    ;; Fix empty \tib{}
    (goto-char (point-min))
    (while (re-search-forward "\\\\tib{\\s-*}" nil t)
      (replace-match "" nil t))))

;; ============================================================================
;; CUSTOM BLOCK HANDLING
;; ============================================================================

(defun lualatex-ml--process-blocks (backend)
  "Convert custom blocks to LaTeX."
  (when (eq backend 'latex)
    ;; #+BEGIN_TIBETAN blocks
    (goto-char (point-min))
    (while (re-search-forward "#\\+BEGIN_TIBETAN" nil t)
      (replace-match "#+BEGIN_EXPORT latex\n\\\\begin{tibetantext}" t t))
    (goto-char (point-min))
    (while (re-search-forward "#\\+END_TIBETAN" nil t)
      (replace-match "\\\\end{tibetantext}\n#+END_EXPORT" t t))
    ;; #+BEGIN_SANSKRIT blocks
    (goto-char (point-min))
    (while (re-search-forward "#\\+BEGIN_SANSKRIT" nil t)
      (replace-match "#+BEGIN_EXPORT latex\n\\\\begin{sanskrittext}" t t))
    (goto-char (point-min))
    (while (re-search-forward "#\\+END_SANSKRIT" nil t)
      (replace-match "\\\\end{sanskrittext}\n#+END_EXPORT" t t))))

;; ============================================================================
;; MAIN PROCESSING
;; ============================================================================

(defun lualatex-ml--process-buffer (backend)
  "Main buffer processing for export."
  (when (eq backend 'latex)
    (set-buffer-file-coding-system 'utf-8-unix)
    (lualatex-ml--process-blocks backend)
    (lualatex-ml--process-tibetan backend)))

;; ============================================================================
;; EXPORT COMMANDS
;; ============================================================================

;;;###autoload
(defun lualatex-multilingual-export-pdf ()
  "Export current org file to PDF with multilingual support."
  (interactive)
  (unless (derived-mode-p 'org-mode)
    (user-error "Not in an org-mode buffer"))
  (unless (executable-find "lualatex")
    (user-error "LuaLaTeX not found. Install TeX Live or MiKTeX"))

  (lualatex-ml--ensure-class-registered)
  (save-buffer)

  (message "Exporting with LuaLaTeX multilingual...")

  (let* ((org-file (buffer-file-name))
         (org-dir (file-name-directory org-file))
         (base-name (file-name-base org-file))
         (build-dir (expand-file-name lualatex-ml-build-directory org-dir))
         (org-export-coding-system 'utf-8-unix)
         (org-latex-compiler "lualatex")
         (org-latex-pdf-process
          (list (format "lualatex -interaction=nonstopmode -output-directory=%s %%f"
                        (shell-quote-argument build-dir))
                (format "lualatex -interaction=nonstopmode -output-directory=%s %%f"
                        (shell-quote-argument build-dir)))))

    (unless (file-exists-p build-dir)
      (make-directory build-dir t))

    (let ((pdf-file (org-latex-export-to-pdf)))
      (when pdf-file
        ;; Move files to build directory if needed
        (dolist (ext '(".tex" ".aux" ".log" ".out" ".toc"))
          (let ((file (expand-file-name (concat base-name ext) org-dir)))
            (when (file-exists-p file)
              (rename-file file (expand-file-name (concat base-name ext) build-dir) t))))

        ;; Clean intermediate files
        (when lualatex-ml-clean-intermediate
          (dolist (ext '(".tex" ".aux" ".log" ".out" ".toc" ".fls" ".fdb_latexmk"))
            (let ((file (expand-file-name (concat base-name ext) build-dir)))
              (when (file-exists-p file)
                (delete-file file)))))

        (message "PDF exported: %s" pdf-file)
        pdf-file))))

;;;###autoload
(defun lualatex-multilingual-export-and-open ()
  "Export to PDF and open the result."
  (interactive)
  (let ((pdf-file (lualatex-multilingual-export-pdf)))
    (when (and pdf-file (file-exists-p pdf-file))
      (org-open-file pdf-file))))

;; ============================================================================
;; FONT COMMANDS
;; ============================================================================

;;;###autoload
(defun lualatex-multilingual-check-fonts ()
  "Check available fonts for Tibetan and Sanskrit."
  (interactive)
  (let ((tibetan (lualatex-ml--get-available-fonts
                  '("Noto Sans Tibetan" "Noto Serif Tibetan" "Kailasa"
                    "Microsoft Himalaya" "Tibetan Machine Uni")))
        (sanskrit (lualatex-ml--get-available-fonts
                   '("Noto Sans Devanagari" "Noto Serif Devanagari"
                     "Siddhanta" "Sanskrit 2003"))))
    (message "Tibetan: %s | Sanskrit: %s"
             (or tibetan "NONE")
             (or sanskrit "NONE"))))

;;;###autoload
(defun lualatex-multilingual-use-noto ()
  "Switch to Noto fonts."
  (interactive)
  (setq lualatex-ml-tibetan-font "Noto Sans Tibetan"
        lualatex-ml-sanskrit-font "Noto Sans Devanagari"
        lualatex-ml-prefer-noto t)
  (lualatex-ml--ensure-class-registered)
  (message "Switched to Noto fonts"))

;; ============================================================================
;; SETUP
;; ============================================================================

;;;###autoload
(defun lualatex-multilingual-setup ()
  "Set up multilingual LaTeX export."
  (interactive)
  (lualatex-ml--ensure-class-registered)
  (add-hook 'org-export-before-processing-hook #'lualatex-ml--process-buffer)
  (setq-default org-latex-compiler "lualatex")
  (message "LuaLaTeX multilingual export ready"))

;; Auto-setup
(with-eval-after-load 'ox-latex
  (lualatex-multilingual-setup))

;; ============================================================================
;; VERSION
;; ============================================================================

(defconst lualatex-multilingual-version "1.0.0")

(defun lualatex-multilingual-version ()
  "Display version."
  (interactive)
  (message "LuaLaTeX Multilingual v%s" lualatex-multilingual-version))

(provide 'lualatex-multilingual)
;;; lualatex-multilingual.el ends here
