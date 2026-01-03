# lualatex-multilingual

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](https://www.gnu.org/licenses/gpl-3.0)
[![Emacs](https://img.shields.io/badge/Emacs-27.1+-purple.svg)](https://www.gnu.org/software/emacs/)

LuaLaTeX export for Org-mode with automatic Tibetan and Sanskrit support.

## Features

- **Automatic Tibetan Detection** - Tibetan Unicode text is automatically wrapped with proper font commands
- **Sanskrit/Devanagari Blocks** - Use `#+BEGIN_SANSKRIT` blocks for Devanagari text
- **Smart Font Detection** - Auto-detects Noto, Kailasa, or other available fonts
- **Build Directory** - Keeps intermediate LaTeX files organized
- **Clean Export** - Automatic cleanup of .aux, .log files

## Installation

### Option 1: Git Clone

```bash
git clone https://github.com/carsten-paul-code/lualatex-multilingual.git ~/.emacs.d/lualatex-multilingual
```

Add to your `init.el`:

```elisp
(add-to-list 'load-path "~/.emacs.d/lualatex-multilingual")
(require 'lualatex-multilingual)
```

### Option 2: use-package with straight.el

```elisp
(use-package lualatex-multilingual
  :straight (:host github :repo "carsten-paul-code/lualatex-multilingual"))
```

## Requirements

- **LuaLaTeX** (from TeX Live or MiKTeX)
- **Tibetan fonts**: Noto Sans Tibetan, Kailasa (macOS), or Tibetan Machine Uni
- **Devanagari fonts**: Noto Sans Devanagari or similar

### Installing Fonts

**macOS**: Kailasa is built-in. Install Noto fonts from Google Fonts.

**Linux**:
```bash
sudo apt install fonts-noto-core fonts-tibetan-machine
```

**Windows**: Download Noto fonts from fonts.google.com

## Usage

### Quick Export

```
M-x lualatex-multilingual-export-pdf
M-x lualatex-multilingual-export-and-open
```

### Standard Org Export

After setup, use standard org export:
```
C-c C-e l o   (export to PDF and open)
C-c C-e l p   (export to PDF)
```

### Tibetan Text

Tibetan Unicode is automatically detected and wrapped:

```org
The term བྱང་ཆུབ་སེམས་དཔའ (bodhisattva) means...
```

### Custom Blocks

Use special blocks for longer passages:

```org
#+BEGIN_TIBETAN
བཅོམ་ལྡན་འདས་ལ་ཕྱག་འཚལ་ལོ།
སངས་རྒྱས་ཆོས་དང་དགེ་འདུན་ལ།
#+END_TIBETAN

#+BEGIN_SANSKRIT
नमो बुद्धाय धर्माय संघाय च
#+END_SANSKRIT
```

### Inline Commands

In LaTeX export, use these commands:
- `\tib{...}` - Tibetan text
- `\skt{...}` - Sanskrit text
- `\term{...}` - Technical term (bold)

## Configuration

```elisp
;; Font preferences
(setq lualatex-ml-tibetan-font "Noto Sans Tibetan")  ; or nil for auto-detect
(setq lualatex-ml-sanskrit-font "Noto Sans Devanagari")
(setq lualatex-ml-prefer-noto t)  ; prefer Noto over platform fonts

;; Detection
(setq lualatex-ml-auto-detect-tibetan t)  ; auto-wrap Tibetan
(setq lualatex-ml-enhanced-detection t)   ; multi-pass detection

;; Build settings
(setq lualatex-ml-build-directory "latex-build")
(setq lualatex-ml-clean-intermediate t)  ; clean .aux, .log files
```

## Org Document Setup

For best results, add to your org file:

```org
#+LATEX_CLASS: multilingual
#+LATEX_COMPILER: lualatex
#+OPTIONS: toc:nil
```

## Commands

| Command | Description |
|---------|-------------|
| `lualatex-multilingual-export-pdf` | Export to PDF |
| `lualatex-multilingual-export-and-open` | Export and open PDF |
| `lualatex-multilingual-check-fonts` | Show available fonts |
| `lualatex-multilingual-use-noto` | Switch to Noto fonts |
| `lualatex-multilingual-setup` | Initialize (auto-run) |

## Troubleshooting

### Tibetan text not rendering

1. Check fonts: `M-x lualatex-multilingual-check-fonts`
2. Ensure LuaLaTeX is installed: `which lualatex`
3. Check the `.log` file in `latex-build/` directory

### Wrong font used

```elisp
(setq lualatex-ml-tibetan-font "Your Preferred Font")
(lualatex-multilingual-setup)
```

## Author

Carsten Paul <post@carstenpaul.de>

## License

GPL-3.0
