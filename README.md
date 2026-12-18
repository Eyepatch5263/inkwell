# Inkwell

Inkwell is a Flutter notebook app with a warm ivory, terracotta, and peach visual style. This pass prioritizes a tablet-first, stylus-led writing workspace; the existing library and marketplace experience are intentionally left for a later phase. Android, web, and Windows project scaffolding is included.

## Run

```sh
flutter pub get
flutter run
```

For a browser, use `flutter run -d chrome`. For Android, connect a device with USB debugging enabled and run `flutter run`, or build with `flutter build apk --debug`. Production distribution needs your own signing key and release configuration.

## Editor capabilities

- Immersive canvas with compact toolbars, document information, distraction-free mode, a page navigator, and floating page/zoom controls.
- Stylus-only inking by default. Finger input does not create marks and remains available for viewport navigation. An inverted stylus can invoke the eraser where the platform reports that pointer kind; this is not hardware-level palm rejection.
- Document-space writing on a transformed viewport, pinch navigation, zoom from 25% to 500%, fit-to-width, fit-page, double-tap fit, reset, and remembered zoom/translation per notebook. Stylus writing does not pan the viewport; fingers remain available for navigation.
- Pen colors and per-tool stroke-width controls live alongside the tool selector. Navigating past the bottom of a page advances to the next page or appends a blank page automatically.
- Distinct renderer behavior for natural pen, ballpoint, fountain, calligraphy, pencil, brush, and translucent highlighter strokes. Captured strokes retain pressure, tilt, pointer kind, timestamp, opacity, smoothing, nib-angle, and taper metadata when supplied.
- Swept-capsule partial erasing clips stroke segments continuously, splits retained fragments, and interpolates aligned pressure, timestamp, and tilt samples. Whole-stroke erasing is a selectable alternative. The cursor and radius setting are visible.
- Separate paper and ink paint layers, active-stroke/interaction repaint notifications, and repaint boundaries around stable layers.
- Blank, ruled, dotted, grid, graph, engineering, Cornell, isometric, music, cream, and dark paper appearances. Paper choices do not change the app theme.
- Multiple notebook pages, page add/duplicate/delete, shapes and tables, text/sticky-note objects, image insertion, PDF page import, and PDF export/printing.
- Page-local undo/redo snapshots and incremental autosave. Existing `inkwell.v1` libraries are migrated to an index plus per-notebook records while retaining the legacy source until the new index and records are written.

## Current limits

This is not complete Notewise/Goodnotes parity. It does not yet provide a pixel-mask eraser, eraser layer filters, freeform lasso, resize/rotate handles, cross-page selection, shape recognition, ruler/protractor, editable text formatting, custom pressure curves, configurable pen presets, color/paper spacing controls, or a continuous scrolling/virtualized page stack. Pages are advanced discretely, with a new page appended when the user navigates beyond the current last page. Pen rendering uses vector approximations and stored stroke samples; no frame-rate benchmark is claimed. Hardware palm rejection and stylus-button support depend on operating-system and browser APIs and are not guaranteed.

The marketplace has not been redesigned in this editor-first phase. No cloud accounts, sync, collaboration, OCR, handwriting recognition, audio capture, or AI features are provided.

Local data is stored as JSON records through `shared_preferences`, including embedded images and rasterized PDF pages. It is suitable for a small personal library, not a production database for very large notebooks. Browser data can be lost when site storage is cleared. Export backups regularly. No encryption or cloud backup is provided.

PDF imports are rasterized and limited to the first 20 pages per file at 85 DPI; imported text is not searchable. Image imports are limited to 8 MB. Platform support for PDF rasterization and printing depends on the printing plugin. Exported canvas pages are raster images. Undo history resets when changing pages or closing a notebook. Text objects are not editable in place after placement.

## Tests and source map

Run the automated checks with:

```sh
flutter analyze
flutter test
```

Tests cover notebook serialization and copying, legacy storage migration, paper-layer cache invalidation, eraser clipping/metadata, notebook creation and search, drawing undo/redo, typed-note saving, stylus-versus-viewport gesture behavior, pen controls, double-tap fit, automatic page navigation, and responsive layouts. Stylus hardware, native PDF, file-picker, and printing behavior still need validation on target devices.

- `lib/app.dart`: notebook library, persistence migration, import/export, and per-notebook writes.
- `lib/workspace.dart`: responsive notebook library and existing marketplace entry point.
- `lib/editor.dart`: editor layout, pointer input, transformations, tool controls, and PDF workflows.
- `lib/canvas_painter.dart`: paper and ink painters, vector pen rendering, and interaction overlays.
- `lib/ink_eraser.dart`: continuous vector erasing and stroke-fragment interpolation.
- `lib/models.dart`: serializable notebook, page, and stroke models.
- `test/ink_eraser_test.dart`, `test/storage_migration_test.dart`, and `test/widget_test.dart`: geometry, migration, and widget coverage.

The `image` dependency is pinned to 4.5.4 because a newer resolver-selected image/archive combination was incompatible with the Flutter SDK used by the project.
