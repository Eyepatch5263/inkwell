# Inkwell

A Flutter notes app inspired by handwriting-first notebooks, with an original warm ivory, terracotta, and peach interface, editorial typography, patterned notebook covers, and a floating mobile navigation bar. Android, web and Windows projects are included.

## Run

```sh
flutter pub get
flutter run
```

For a browser: `flutter run -d chrome`. For Android: connect a device with USB debugging enabled and run `flutter run`, or build with `flutter build apk --debug`. Production distribution needs your own signing key and release configuration.

## Implemented

- Responsive notebook library, searchable titles/text/folders, recent/alphabetical sorting.
- Named folders when creating notebooks, favorites, duplication, trash and restore.
- Multiple canvas pages, dot/line/grid/blank/Cornell templates.
- Pen and pencil with stylus pressure samples; adjustable colors and stroke width.
- Highlighter, whole-object eraser, selection/moving/deleting objects.
- Lines, arrows, rectangles, ellipses, 3-column/4-row tables, opaque study tape.
- Canvas text, sticky notes, image insertion, typed notebook text.
- Undo/redo (60 snapshots per active page), zoom/pan mode, zoom reset.
- Stylus-only mode to ignore touch drawing; this is not hardware-level palm detection.
- Local autosave with save status, JSON backup export and additive backup import.
- PDF import as page backgrounds, annotations, multi-page PDF export/printing.

## Use

Create a notebook with New notebook on desktop or the peach + button on phones. Choose its folder and cover color. Use Folders in the phone navigation bar to open all collections and Trash. Choose a tool from the horizontally scrollable palette. Select an object by tapping its bounds, then drag it or use Delete. Eraser removes entire objects whose bounds it touches. Pan mode enables dragging and pinch zoom; switch back to a drawing tool to write. Add pages using the bottom bar. Notes switches to a plain-text editor. PDF controls are in the top bar; backup controls are in the library's three-dot menu.

## Current limits

This is a working local-first starter, not complete Notewise feature parity. It does not yet include cloud accounts/sync, real-time collaboration, OCR/handwriting recognition, audio recording/transcription, AI tools, rich-text document editing, freeform polygon lasso, object resizing/rotation, editable table cells, scanned-document perspective correction, advanced brushes, a laser pointer, or a calibrated ruler.

Local data is stored as JSON through shared_preferences, including embedded images. It is suitable for a small personal library, not a production database for large notebooks. Browser data can be lost when site storage is cleared. Export backups regularly. A production version should use transactional database storage and separate attachment files. No encryption or cloud backup is provided.

PDF imports are rasterized and limited to the first 20 pages per file at 85 DPI. PDF text is not searchable after import. Image imports are limited to 8 MB. Platform support for PDF rasterization/printing depends on the printing plugin and browser; errors are surfaced in the UI. Exported canvases are raster images. The plain-text PDF appendix uses the PDF package's default fonts, so non-Latin text may need embedded Unicode fonts. PDF/device integrations require manual validation on your target device.

Undo history resets when changing pages or closing a notebook. Study tape is a colored rectangle: select/move or erase it to reveal underlying content. Text objects cannot yet be edited in place. Selected object outlines are excluded from PDF export.

## Source

- `lib/app.dart`: notebook creation, import/export, persistence.
- `lib/workspace.dart`: responsive library, sidebar, cover cards, and mobile navigation.
- `lib/design.dart`: shared visual system, bundled typography, original cover artwork.
- `lib/editor.dart`: editor, pointer input, tools, painting, PDFs.
- `lib/models.dart`: serializable notebook/page/mark models.
- `test/widget_test.dart`: serialization, creation/search, canvas history, saving and responsive layout tests.

The image package is pinned to 4.5.4 because the dependency resolver selected an incompatible newer image/archive combination with this installed Flutter SDK.

## Design references and assets

The redesigned interface takes general inspiration from Dribbble's Android UI collection, Paperpillar's Minimal Note Taking App, and Valeria's Notes Mobile App. All interface illustrations and notebook patterns are original Flutter drawings; no Dribbble artwork is included.

- https://dribbble.com/tags/android-ui
- https://dribbble.com/shots/26752071-Minimal-Note-Taking-App
- https://dribbble.com/shots/21565084-Notes-Mobile-App

Manrope and DM Serif Display are bundled locally under the SIL Open Font License. License files are included in `assets/fonts/`. The app does not fetch fonts at runtime.

## Validation and previews

`flutter test` runs the workflow tests. To render real Flutter screenshots of the phone library, desktop library, and canvas editor:

```sh
flutter test --dart-define=RENDER_PREVIEWS=true --update-goldens
```

The screenshot cases are skipped during normal test runs. Their PNGs are previews, not separate app mockups. Test coverage includes JSON serialization, independent notebook copies, notebook creation/search, drawing undo/redo, typed note saving, and phone layouts. Native PDF, file-picker, printing and stylus hardware behavior still need validation on physical devices.

