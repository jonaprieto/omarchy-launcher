# Omarchy Launcher

[![Version](https://badgen.net/github/tag/jonaprieto/omarchy-launcher?label=version)](https://github.com/jonaprieto/omarchy-launcher/releases/latest)
[![Omarchy plugin](https://badgen.net/badge/Omarchy/plugin/orange)](https://omarchy.org)
[![Built with QML](https://badgen.net/badge/built%20with/QML/green)](https://doc.qt.io/qt-6/qtqml-index.html)
[![Test](https://github.com/jonaprieto/omarchy-launcher/actions/workflows/test.yml/badge.svg)](https://github.com/jonaprieto/omarchy-launcher/actions/workflows/test.yml)
[![License: MIT](https://badgen.net/badge/license/MIT/blue)](LICENSE)

Find and preview files, do math and open web pages from the [Omarchy](https://omarchy.org) menu. Everything the menu already does stays the same.

<img src="screenshot.png" alt="Searching for thesis lists files, folders and visited pages. Below, a calculation shows its result." width="520">

## Install

```bash
omarchy plugin add https://github.com/jonaprieto/omarchy-launcher.git --enable
```

The plugin takes the place of the Omarchy menu and its bar icon, and opens with the same shortcut, **Super+Space**. It was tested with Omarchy 4.6.3.

There is nothing else to install. The plugin uses `fd`, `fzf`, `sqlite`, `bat`, `poppler`, `ffmpegthumbnailer` and `wl-clipboard`, which come with Omarchy.

## Use

Open the launcher and type.

| Type | To get |
| --- | --- |
| `thesis` | Apps, menu entries, files, folders and web pages that match. Files and pages need three letters. |
| `.bashrc` | Hidden files too. Start with a dot. |
| `(1920 + 640) / 1.6` | The result. Enter copies it. |
| `github.com` | That page in your browser. |
| `web news` | Only pages you have visited. `web` and a space lists the latest. |

Letters can be missing: `frfx` finds Firefox. What you open from the launcher moves up in later searches.

The math understands `+ - * / % ^` and parentheses.

## Keys

| Key | Action |
| --- | --- |
| **Ctrl+J** / **Ctrl+K** | Down / up |
| **Ctrl+D** / **Ctrl+U** | Six rows down / up. With text typed, Ctrl+U clears it. |
| **Ctrl+L** / **Ctrl+H** | Open / go back |
| **Space** | Preview the selected file, once you have moved |

The arrows, Enter and Esc work as in the Omarchy menu.

## Preview

Move to a file with the arrows or **Ctrl+J**, then press **Space**. The list stays beside the preview: press **j** and **k**, or the arrows, to see the next and previous results. Enter opens the file. Space or Esc closes the preview.

Before you move, Space types a space as usual.

<img src="preview.png" alt="Results for thesis on the left, with analysis.py selected and its code in colour on the right" width="800">

It shows pictures, the first page of a PDF, a frame of a video, formatted Markdown, code in the colours of your theme, and what is in a folder. Other files show only their size and date. Images inside Markdown are left out, so a preview never loads anything from the web.

## What it reads

- **Files:** the names of everything in your home folder, except inside `.git`, `node_modules` and `__pycache__`. It reads what a file contains only when you preview it.
- **Web pages:** the history of Chrome, Chromium and Brave. Firefox is not supported.

The lists are rebuilt each time you open the launcher and stay in `$XDG_RUNTIME_DIR/omarchy-launcher`, which is emptied when you log out. The last 200 things you opened are in `~/.local/state/omarchy/launcher-recent.json`. Delete that file and restart the shell to forget them. The plugin sends nothing over the network.

## Update

```bash
omarchy plugin update jonaprieto.launcher
omarchy restart shell
```

The restart loads the new code. Hover over the bar icon to see the version.

## Remove

```bash
omarchy plugin remove jonaprieto.launcher
```

The Omarchy menu comes back by itself.

## Languages

English and Spanish. To add another, copy `i18n/en.json` to a file named after its language code and translate the values.

## Test

```bash
node test_launcher.js
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tst_navigation.qml
omarchy plugin validate "$PWD"
```

## License

[MIT](LICENSE), the same as Omarchy, whose menu this plugin builds on.
