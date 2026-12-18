import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:inkwell/app.dart';
import 'package:inkwell/editor.dart';
import 'package:inkwell/models.dart';
import 'package:inkwell/design.dart';

Future<void> fonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'Editorial': 'assets/fonts/DMSerifDisplay.ttf',
    'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
  }.entries) {
    await (FontLoader(entry.key)..addFont(rootBundle.load(entry.value))).load();
  }
}

void main() {
  const render = bool.fromEnvironment('RENDER_PREVIEWS');
  for (final size in [const Size(1440, 1000), const Size(390, 844)]) {
    testWidgets('Render library ${size.width}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts();
      await tester.pumpWidget(const InkwellApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(Library),
        matchesGoldenFile(
          size.width > 900 ? '../desktop-preview.png' : '../mobile-preview.png',
        ),
      );
    }, skip: !render);
  }
  testWidgets('Render canvas workspace', (tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts();
    final note = Notebook(
      id: 'preview',
      title: 'The art of paying attention',
      pages: [
        Sheet(
          marks: [
            Mark('Text', 0xFF402C24, 3, [
              const Offset(65, 60),
            ], text: 'A little curiosity\ngoes a long way.'),
            Mark('Highlighter', 0xFFE8B66D, 5, [
              const Offset(75, 99),
              const Offset(268, 99),
            ]),
            Mark(
              'Text',
              0xFF88786C,
              3,
              [const Offset(65, 180)],
              text:
                  '01  Notice the ordinary.\n02  Ask a better question.\n03  Connect the dots.',
            ),
            Mark(
              'Sticky',
              0xFF402C24,
              3,
              [const Offset(385, 170)],
              text: 'What if the next\nbig idea is hiding\nin a small detail?',
            ),
            Mark('Ellipse', 0xFFA75036, 2, [
              const Offset(80, 370),
              const Offset(240, 465),
            ]),
            Mark('Text', 0xFF402C24, 3, [
              const Offset(95, 390),
            ], text: 'Observe'),
            Mark('Arrow', 0xFFA75036, 2, [
              const Offset(250, 415),
              const Offset(340, 415),
            ]),
            Mark('Rectangle', 0xFFA75036, 2, [
              const Offset(350, 370),
              const Offset(540, 465),
            ]),
            Mark('Text', 0xFF402C24, 3, [
              const Offset(375, 390),
            ], text: 'Make something'),
            Mark(
              'Text',
              0xFF88786C,
              3,
              [const Offset(65, 550)],
              text:
                  'Leave room for the unexpected.\nThat is where good ideas begin.',
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: inkwellTheme(),
        home: Editor(note: note, onSave: () async {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(Editor),
      matchesGoldenFile('../editor-preview.png'),
    );
  }, skip: !render);
}

