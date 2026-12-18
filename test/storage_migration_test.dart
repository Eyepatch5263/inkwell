import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:inkwell/app.dart';
import 'package:inkwell/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('legacy library migrates safely to per-notebook records', (
    tester,
  ) async {
    final legacy = Notebook(
      id: 'legacy-1',
      title: 'Preserved notebook',
      body: 'Legacy content',
      pages: [
        Sheet(
          paper: 'Grid',
          marks: [
            Mark('Pen', 0xFF123456, 3, const [Offset(4, 8)], pressures: [.7]),
          ],
        ),
      ],
    );
    SharedPreferences.setMockInitialValues({
      'inkwell.v1': jsonEncode([legacy.toJson()]),
    });
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const InkwellApp());
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    final ids = (jsonDecode(preferences.getString('inkwell.v2.index')!) as List)
        .cast<String>();
    final migrated = Notebook.fromJson(
      jsonDecode(preferences.getString('inkwell.v2.notebook.legacy-1')!),
    );

    expect(ids, ['legacy-1']);
    expect(migrated.title, 'Preserved notebook');
    expect(migrated.body, 'Legacy content');
    expect(migrated.pages.single.marks.single.pressures, [.7]);
    expect(preferences.getString('inkwell.v1'), isNotNull);
  });
}
