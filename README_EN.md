[Русский](README.md) | **English**

# PPDF v27.0 — Batch PDF Plotting and Merging for AutoCAD

**PPDF** is an AutoLISP application for AutoCAD 2014 and newer. It finds drawing frames (blocks or rectangles) in model space, plots each one to a separate PDF, and merges the sheets into a single PDF file with `pdftk`.

![PPDF v27.0 English UI — main window](images/Main_Form_eng.jpg)

![PPDF v27.0 English UI — settings](images/Settings_eng.jpg)

## Interface versions

Two builds with identical functionality are available:

- **English** — `PPDF_v27_eng.lsp` (plain ASCII), archive `PPDF_v27_eng.zip`; this README describes this build.
- **Russian** — `PPDF_v27.lsp` (ANSI/CP1251), archive `PPDF_v27.zip`; see [README.md](README.md).

Both builds define the `PPDF` command, so load only one of them at a time.

## Features

- **5 frame selection modes:**
  1. **Closed polyline** — pick a sample frame block and a closed `LWPOLYLINE`; matching blocks inside it are plotted.
  2. **Selective** — click blocks or `RECTANG` rectangles (`LWPOLYLINE`); `C` undoes the last pick, `Enter` finishes the selection.
  3. **Single frame** — plot one block or rectangle.
  4. **All frames in drawing** — pick a sample frame block; all matching blocks in model space are plotted.
  5. **Window selection** — pick a sample frame block, then drag a selection window or click frames; matching blocks are plotted.
- **Match by name or dimensions:** in area-based modes (Closed polyline, All frames in drawing, Window selection), blocks are accepted if they have the same name or the same bounding-box dimensions within the tolerance (`Frame size tolerance, %`, default 3; `0` or empty also means 3%). The `Strict name search only` checkbox disables dimension matching. Dimension filtering is not applied in Selective and Single frame modes.
- **3 sheet orientations:** Landscape, Portrait, and Mixed (Auto). In Auto mode the orientation is chosen per frame from its dimensions (width ≥ height — Landscape, otherwise Portrait); sheets with different orientations can be merged into one PDF.
- **Sheet sorting:** By rows (left to right, top to bottom) or By columns.
- **Automatic numbering:** sheets are named `prefix_suffix_NNN.pdf` (numbering starts at `001` on every run), the merged file is `prefix_suffix_merged_NN.pdf`; the merged file number continues from existing files in the folder. If the suffix is empty, `prefix_NNN.pdf` / `prefix_merged_NN.pdf` is used.
- **PDF merge:** after plotting, sheets are automatically merged into `prefix_suffix_merged_NN.pdf` in the output folder. Source PDFs from the current run are deleted or moved to a `<date_time>_merged` subfolder (the `Source files after merge` setting); PDFs that were already in the folder are not touched.
- **Drawing state safety:** World UCS and `PLOTROTMODE=1` are enabled temporarily during plotting; afterwards (even on error) the UCS, plotter, paper size, orientation, plot type and style, and system variables (`PLOTROTMODE`, `BACKGROUNDPLOT`, `CMDECHO`) are restored.
- **Settings persistence:** all parameters are stored in `%APPDATA%\PPDF\ppdf_settings.cfg`.
- **Quick folder and name selection:** `Browse...` and `From DWG` buttons (for the folder and for the file name prefix).
- **Post-plot actions:** `Open file after plotting` and `Open folder after plotting`.

## Requirements

1. **AutoCAD 2014** or newer.
2. **`pdftk.exe`** and **`libiconv2.dll`** — only for PDF merging; both are included in the release archive. Without them plotting still works, but merging is skipped and the plotted sheets remain in a temporary subfolder of the output folder.
   - `pdftk.exe` is located through the AutoCAD Support File Search Path. Add the script folder to the Support File Search Path (`OPTIONS` → "Files" tab), or copy `pdftk.exe` and `libiconv2.dll` into a folder that is already in that path (e.g. `Support`).
   - Standalone alternatives: [pdftk Server](https://www.pdflabs.com/tools/pdftk-server/) or [pdftk-java](https://gitlab.com/pdftk-java/pdftk).

## Installation

1. Download `PPDF_v27_eng.zip` (English UI) or `PPDF_v27.zip` (Russian UI) from the [Releases](https://github.com/Mozzila-ru/PPDF/releases) section and unpack it into a convenient folder (e.g. `C:\PPDF\`). The archive contains the script (`PPDF_v27_eng.lsp` or `PPDF_v27.lsp`), `pdftk.exe`, and `libiconv2.dll`.
2. In AutoCAD, run `APPLOAD` (or `_APPLOAD`).
3. Select `PPDF_v27_eng.lsp` (English UI) or `PPDF_v27.lsp` (Russian UI) and click "Load". For automatic loading, add the file to the Startup Suite.
4. *(Recommended)* Add the script folder to Trusted Locations (`OPTIONS` → "Files" tab → "Trusted Locations") to reduce security warnings when loading LISP and DCL files.
5. To make PDF merging work, add the same folder to the Support File Search Path (`OPTIONS` → "Files" tab), or place `pdftk.exe` and `libiconv2.dll` into a folder that is already in that path.
6. Run the `PPDF` command.

> The English script is saved in ASCII and is independent of the code page. The Russian script is saved in ANSI (CP1251) encoding — do not convert it to UTF-8, otherwise the Russian interface text will break. Load only one of the scripts at a time — both define the `PPDF` command.

## Usage

1. Run the **`PPDF`** command.
2. In the main window, set:
   - **Folder** for PDFs (defaults to Desktop; `Browse...` selects a folder, `From DWG` — the current drawing's folder).
   - **Prefix** and **Suffix** (by default the drawing name is inserted into the prefix; an empty prefix is also replaced with the drawing name; the `From DWG` button next to `File name:` inserts the drawing name into the prefix).
   - **Orientation**: `Landscape`, `Portrait`, or `Mixed (Auto)`.
   - **Numbering order**: `By rows` or `By columns`.
   - **Plot mode**.
   - **After Plotting** actions.
3. If needed, open **`SETTINGS`**: plotter (default `DWG To PDF.pc3`), plot style, paper size, scale (`100` = 1:100, `0` or empty = Fit), frame size tolerance, strict name-only search, source file action. Click `Save`.
   > The `Merge mode` radio buttons (`Last session` / `Current folder` / `Global`) are saved in the settings in v27.0 but do not affect merging — it is always automatic.
4. Click **`P L O T`** and follow the command-line prompts.
5. After plotting: if `Open file after plotting` is enabled (it is on by default) and merging succeeded, the merged PDF opens immediately. If that option is off or merging was not performed, the `PPDF - Done` window appears with `Open folder`, `Open file` (disabled when there is no merged file), `Repeat plot`, and `OK` buttons.

### Frame selection modes

- **Closed polyline:** pick a sample frame block, then a closed `LWPOLYLINE`. Blocks inside it with the same name or dimensions are selected (respecting the tolerance/strict search settings).
- **Selective:** click blocks or `RECTANG` rectangles (`LWPOLYLINE`). `C` undoes the last pick, `Enter` finishes the selection.
- **Single frame:** pick one block or rectangle.
- **All frames in drawing:** pick a sample frame block; all matching blocks in model space will be plotted.
- **Window selection:** pick a sample frame block, then drag a selection window (left-to-right / crossing right-to-left) or click frames; blocks with the same name or dimensions are selected.

## Where settings are stored

`%APPDATA%\PPDF\ppdf_settings.cfg` (usually `C:\Users\<Name>\AppData\Roaming\PPDF\`). Temporary dialog DCL files are generated there as well.

## Release archives

`PPDF_v27_eng.zip` (English UI) and `PPDF_v27.zip` (Russian UI). Each archive contains:

- `PPDF_v27_eng.lsp` — PPDF v27.0 script with the English interface (in `PPDF_v27_eng.zip`);
- `PPDF_v27.lsp` — PPDF v27.0 script with the Russian interface (in `PPDF_v27.zip`);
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
