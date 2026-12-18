import 'dart:convert';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:inkwell/app.dart';
import 'package:inkwell/editor.dart';
import 'package:inkwell/models.dart';
import 'preview_test.dart' show fonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(fonts);
  test('Notebook serialization preserves content and independent copies', () {
    final note = Notebook(
      id: 'a',
      title: 'Research',
      pages: [
        Sheet(
          marks: [
            Mark('Pen', 0xFF000000, 3, [const Offset(10, 20)], pressures: [.6]),
          ],
        ),
      ],
    );
    final restored = Notebook.fromJson(jsonDecode(jsonEncode(note.toJson())));
    expect(restored.pages.first.marks.first.pressures, [.6]);
    final copy = restored.duplicate();
    copy.pages.first.marks.first.points.add(const Offset(30, 40));
    expect(restored.pages.first.marks.first.points.length, 1);
    expect(copy.id, isNot(restored.id));
  });
  test('Paper template changes invalidate the cached paper layer', () {
    final sheet = Sheet(paper: 'Dots');
    final previous = PagePainter(sheet, paperOnly: true);
    sheet.paper = 'Engineering';
    final updated = PagePainter(sheet, paperOnly: true);

    expect(updated.shouldRepaint(previous), isTrue);
  });
  testWidgets('Library search and notebook creation', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const InkwellApp());
    await tester.pumpAndSettle();
    expect(find.text('Your notebooks'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'learning');
    await tester.pumpAndSettle();
    expect(find.text('Things I’m learning'), findsOneWidget);
    expect(find.text('Design things that feel good'), findsNothing);
    await tester.tap(find.text('New notebook'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Notebook title'),
      'Test notebook',
    );
    await tester.tap(find.text('Create notebook'));
    await tester.pumpAndSettle();
    expect(find.byType(Editor), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Canvas draws, undoes, redoes and saves typed notes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final note = Notebook(id: 'test', title: 'Test');
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Editor(
          note: note,
          onSave: () async {
            saves++;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Ink color'), findsNWidgets(6));
    final widthButton = find.byTooltip('Adjust stroke width for Pen');
    await tester.ensureVisible(widthButton);
    await tester.tap(widthButton);
    await tester.pumpAndSettle();
    expect(find.text('Pen stroke width'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    final paper = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter is PagePainter &&
          (w.painter as PagePainter).paperOnly,
    );
    final canvas = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    final viewport = canvas.transformationController!;
    final initialTransform = viewport.value.clone();
    var origin = tester.getTopLeft(paper);
    final finger = await tester.startGesture(
      origin + const Offset(40, 40),
      kind: PointerDeviceKind.touch,
    );
    await finger.moveBy(const Offset(20, 10));
    await finger.up();
    await tester.pumpAndSettle();
    expect(note.pages.first.marks, isEmpty);
    expect(
      viewport.value.entry(1, 3),
      greaterThan(initialTransform.entry(1, 3)),
    );

    origin = tester.getTopLeft(paper);
    final beforeWriting = viewport.value.clone();
    final stylus = await tester.startGesture(
      origin + const Offset(40, 40),
      kind: PointerDeviceKind.stylus,
    );
    await stylus.moveBy(const Offset(100, 70));
    await stylus.up();
    await tester.pumpAndSettle();
    expect(note.pages.first.marks.length, 1);
    expect(viewport.value.entry(0, 3), beforeWriting.entry(0, 3));
    expect(viewport.value.entry(1, 3), beforeWriting.entry(1, 3));
    expect(
      viewport.value.getMaxScaleOnAxis(),
      beforeWriting.getMaxScaleOnAxis(),
    );

    final beforeFit = viewport.value.getMaxScaleOnAxis();
    origin = tester.getTopLeft(paper);
    final fitPoint = origin + const Offset(35, 35);
    await tester.tapAt(fitPoint);
    await tester.tapAt(fitPoint);
    await tester.pumpAndSettle();
    expect(viewport.value.getMaxScaleOnAxis(), lessThan(beforeFit));

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(note.pages.first.marks, isEmpty);
    await tester.tap(find.byTooltip('Redo'));
    await tester.pumpAndSettle();
    expect(note.pages.first.marks.length, 1);
    await tester.tap(find.byTooltip('More notebook actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open typed notes'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byWidgetPredicate((w) => w is TextField && w.maxLines == null),
      'A saved thought',
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(note.body, 'A saved thought');
    expect(saves, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Canvas advances to existing pages and appends on downward navigation',
    (tester) async {
      tester.view.physicalSize = const Size(1100, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final note = Notebook(
        id: 'pages',
        title: 'Pages',
        pages: [Sheet(), Sheet()],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Editor(note: note, onSave: () async {}),
        ),
      );
      await tester.pumpAndSettle();

      final paper = find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter is PagePainter &&
            (w.painter as PagePainter).paperOnly,
      );

      Future<void> swipeToNextPage() async {
        final origin = tester.getTopLeft(paper);
        final gesture = await tester.startGesture(
          origin + const Offset(45, 110),
          kind: PointerDeviceKind.touch,
        );
        for (var step = 0; step < 14; step++) {
          await gesture.moveBy(const Offset(0, -50));
          await tester.pump();
        }
        await gesture.up();
        await tester.pumpAndSettle();
      }

      await swipeToNextPage();
      expect(note.pages.length, 2);
      expect(find.text('2 / 2'), findsOneWidget);

      await swipeToNextPage();
      expect(note.pages.length, 3);
      expect(find.text('3 / 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Phone library and editor have no layout errors', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const InkwellApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('A little room for big ideas'));
    await tester.pumpAndSettle();
    expect(find.byType(Editor), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
