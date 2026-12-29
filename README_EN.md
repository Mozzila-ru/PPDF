**[Русский](README.md) | English**

# PPDF v27.0 — Batch PDF Plotting and Merging for AutoCAD

**PPDF** is an AutoLISP application for AutoCAD 2014 and newer. It finds frames (blocks or rectangles) in model space, plots each one to a separate PDF, and merges the sheets into a single file using `pdftk`.

![PPDF v27.0 main window](images/Main_Form.jpg)

![PPDF v27.0 settings window](images/Settings.jpg)

## Features

- **5 frame selection modes:**
  1. **Closed polyline** — pick a sample frame block and a closed `LWPOLYLINE`; blocks inside it are plotted.
  2. **Manual** — click blocks or `RECTANG` rectangles (`LWPOLYLINE`); `C` undoes the last pick, `Enter` finishes.
  3. **Single frame** — plot one block or rectangle.
  4. **All drawing frames** — pick a sample frame block; all matching blocks in model space are plotted.
  5. **Arbitrary window selection** — pick a sample frame block, then select an area or pick blocks; matching blocks are plotted.
- **Match by name or dimensions:** in area-based modes (polyline, all frames, window selection), blocks are accepted if they have the same name or the same bounding-box dimensions within the tolerance (`Допуск габаритов рамок, %`, default 3). The "Строгий поиск только по имени" (strict name-only search) checkbox disables dimension matching. Dimension filtering is not applied in Manual and Single frame modes.
- **3 sheet orientations:** landscape, portrait, and mixed (auto). In auto mode the orientation is chosen per frame from its dimensions; sheets with different orientations can be merged into one PDF.
- **Sheet sorting:** by rows (left to right, top to bottom) or by columns.
- **Automatic numbering:** sheets are named `prefix_suffix_NNN.pdf`, the merged file is `prefix_suffix_merged_NN.pdf`. The merged file number continues from existing files in the folder. If the suffix is empty, `prefix_NNN.pdf` / `prefix_merged_NN.pdf` is used.
- **PDF merge:** after plotting, sheets are automatically merged into `prefix_suffix_merged_NN.pdf` in the output folder. Source PDFs are deleted or moved to a `<date_time>_merged` subfolder (the "Исходники после слияния" setting).
- **Drawing state safety:** world UCS and `PLOTROTMODE=1` are enabled temporarily during plotting; the previous UCS, plotter/layout settings, and system variables are restored afterwards (even on error).
- **Settings persistence:** all parameters are stored in `%APPDATA%\PPDF\ppdf_settings.cfg`.
- **Quick folder and name selection:** buttons "Обзор..." (Browse), "Из DWG" (From DWG), "Взять из DWG" (Take from DWG).
- **Post-plot actions:** "Открыть файл после печати" (Open file after plotting), "Открыть папку после печати" (Open folder after plotting).

## Requirements

1. **AutoCAD 2014** or newer.
2. **`pdftk.exe`** and **`libiconv2.dll`** — only for PDF merging; both are included in the release archive. Without them plotting still works, but merging is skipped and the plotted sheets remain in a temporary subfolder of the output folder.
   - Standalone alternatives: [pdftk Server](https://www.pdflabs.com/tools/pdftk-server/) or [pdftk-java](https://gitlab.com/pdftk-java/pdftk).
   - `pdftk.exe` must be located next to the script, in the AutoCAD support folder, or in any folder from the Support File Search Path.

## Installation

1. Download `PPDF_v27.zip` from the [Releases](https://github.com/Mozzila-ru/PPDF/releases) section and unpack it into a convenient folder (e.g. `C:\PPDF\`). The archive contains `PPDF_v27.lsp`, `pdftk.exe`, and `libiconv2.dll`.
2. In AutoCAD, run `APPLOAD` (or `_APPLOAD`).
3. Select `PPDF_v27.lsp` and click "Load". For automatic loading, add the file to the Startup Suite.
4. *(Recommended)* Add the script folder to Trusted Locations: `OPTIONS` → "Files" tab → "Trusted Locations".
5. Run the `PPDF` command.

> The script is saved in ANSI (CP1251) encoding. Do not convert it to UTF-8, otherwise the Russian interface text will break.

## Usage

1. Run the **`PPDF`** command.
2. In the main window, set:
   - **Folder** for PDFs (buttons "Обзор..." or "Из DWG" — the current drawing's folder).
   - **Prefix and suffix** (the "Взять из DWG" button inserts the drawing name into the prefix).
   - **Orientation**: landscape, portrait, or mixed (auto).
   - **Numbering order**: by rows or by columns.
   - **Plot mode**.
   - **Post-plot actions**.
3. If needed, open **"НАСТРОЙКИ"** (Settings): plotter (default `DWG To PDF.pc3`), plot style, paper size, scale (`100` = 1:100, `0` or empty = fit), dimension tolerance, strict name-only search, merge mode, source file action. Click "Сохранить" (Save).
4. Click **"ПЕЧАТЬ"** (Plot) and follow the command-line prompts.
5. When finished, the "Готово" (Done) window appears with "Открыть папку" (Open folder), "Открыть файл" (Open file), "Повторить печать" (Plot again), and "OK" buttons.

### Frame selection modes

- **Closed polyline:** pick a sample frame block, then a closed `LWPOLYLINE`. Blocks inside it with the same name or dimensions are selected (respecting the tolerance/strict search settings).
- **Manual:** click blocks or `RECTANG` rectangles (`LWPOLYLINE`). `C` undoes the last pick, `Enter` finishes the selection.
- **Single frame:** pick one block or rectangle.
- **All drawing frames:** pick a sample frame block; all matching blocks in model space will be plotted.
- **Arbitrary window selection:** pick a sample frame block, then draw a selection area or pick blocks; blocks with the same name or dimensions are selected.

## Where settings are stored

`%APPDATA%\PPDF\ppdf_settings.cfg` (usually `C:\Users\<Name>\AppData\Roaming\PPDF\`). Temporary dialog DCL files are generated there as well.

## Release archive

`PPDF_v27.zip`:

- `PPDF_v27.lsp` — PPDF v27.0 script;
- `pdftk.exe` — PDF merging;
- `libiconv2.dll` — library required by `pdftk.exe`.

## Feedback

Found a bug or have an idea? Open an [Issue](https://github.com/Mozzila-ru/PPDF/issues) in this repository.

## License

This project is distributed under the MIT License. See the [LICENSE](LICENSE) file for details.

## Third-party components

The release archive includes third-party programs distributed under their own licenses (they are not part of the PPDF code):

- **[pdftk](https://www.pdflabs.com/tools/pdftk-server/)** (PDF Labs) — PDF file merging. Licensed under **GNU GPL v2**.
- **[libiconv2.dll](https://www.gnu.org/software/libiconv/)** (GNU libiconv) — an encoding-conversion library required by `pdftk.exe`. Licensed under **GNU LGPL**.

## Acknowledgments

The PPDF project evolved thanks to the ideas and architectural decisions of the following open-source projects:

- **[LXPDF](https://github.com/Lynxy039/LXPDF)** (author: [Lynxy039](https://github.com/Lynxy039)) — batch export of frames from model space, sheet sorting (by rows/columns), and selection of blocks inside a closed polyline.
- **[autocad-batch-plot (BPDF)](https://github.com/beastt1992/autocad-batch-plot)** (author: [beastt1992](https://github.com/beastt1992), MIT) — DCL dialog interface structure, automatic frame block detection by mouse click, and saving user settings between sessions.

Thanks to the authors for their open code and contribution to the AutoCAD community!
