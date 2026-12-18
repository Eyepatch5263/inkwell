import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:inkwell/ink_eraser.dart';
import 'package:inkwell/models.dart';

void main() {
  group('eraseStrokeSegment', () {
    test('returns an original-equivalent independent copy when untouched', () {
      final mark = Mark(
        'Pen',
        0xFF123456,
        3,
        const [Offset(0, 10), Offset(5, 10)],
        text: 'metadata',
        image: 'asset.png',
        fontSize: 22,
        textWidth: 180,
        bold: true,
        pressures: [.3, .8],
      );

      final result = eraseStrokeSegment(
        mark,
        const Offset(0, 0),
        const Offset(5, 0),
        1,
      );

      expect(result, hasLength(1));
      expect(identical(result.single, mark), isFalse);
      expect(jsonEncode(result.single.toJson()), jsonEncode(mark.toJson()));
      result.single.points.add(const Offset(8, 10));
      expect(mark.points, hasLength(2));
    });

    test('returns no fragments when the entire stroke is erased', () {
      final mark = Mark('Pen', 0xFF000000, 2, const [
        Offset(0, 0),
        Offset(5, 0),
        Offset(10, 0),
      ]);

      expect(
        eraseStrokeSegment(mark, const Offset(-1, 0), const Offset(11, 0), .5),
        isEmpty,
      );
    });

    test('splits a mid-stroke erase into two retained fragments', () {
      final mark = Mark('Pen', 0xFF000000, 2, const [
        Offset(0, 0),
        Offset(10, 0),
        Offset(20, 0),
      ]);

      final result = eraseStrokeSegment(
        mark,
        const Offset(10, -1),
        const Offset(10, 1),
        2,
      );

      expect(result, hasLength(2));
      expect(result[0].points.first.dx, closeTo(0, 1e-9));
      expect(result[0].points.last.dx, closeTo(7, 1e-9));
      expect(result[1].points.first.dx, closeTo(13, 1e-9));
      expect(result[1].points.last.dx, closeTo(20, 1e-9));
      expect(result.every((fragment) => fragment.points.isNotEmpty), isTrue);
    });

    test('swept eraser catches a crossing segment with outside endpoints', () {
      final mark = Mark('Pen', 0xFF000000, 2, const [
        Offset(5, -5),
        Offset(5, 5),
      ]);

      final result = eraseStrokeSegment(
        mark,
        const Offset(0, 0),
        const Offset(10, 0),
        .5,
      );

      expect(result, hasLength(2));
      expect(result[0].points.last.dy, closeTo(-1.5, 1e-9));
      expect(result[1].points.first.dy, closeTo(1.5, 1e-9));
    });

    test('accounts for the rendered width of translucent highlighter ink', () {
      final mark = Mark('Highlighter', 0x6633AAFF, 4, const [
        Offset(0, 0),
        Offset(100, 0),
      ]);

      final result = eraseStrokeSegment(
        mark,
        const Offset(50, -1),
        const Offset(50, 1),
        2,
      );

      expect(result, hasLength(2));
      expect(result[0].points.last.dx, closeTo(38, 1e-9));
      expect(result[1].points.first.dx, closeTo(62, 1e-9));
    });

    test('interpolates pressure and preserves Mark attributes', () {
      final mark = Mark(
        'Pen',
        0xFFABCDEF,
        6,
        const [Offset(0, 0), Offset(10, 0), Offset(20, 0)],
        text: 'preserved',
        image: 'image-ref',
        fontSize: 24,
        textWidth: 240,
        bold: true,
        pressures: [.2, .6, 1],
        timestampsMs: [100, 200, 300],
        tilts: [0, 30, 60],
      );

      final result = eraseStrokeSegment(
        mark,
        const Offset(10, -1),
        const Offset(10, 1),
        2,
      );

      expect(result, hasLength(2));
      for (final fragment in result) {
        expect(fragment.points, isNotEmpty);
        expect(fragment.pressures, hasLength(fragment.points.length));
        expect(fragment.timestampsMs, hasLength(fragment.points.length));
        expect(fragment.tilts, hasLength(fragment.points.length));
        expect(fragment.tool, mark.tool);
        expect(fragment.color, mark.color);
        expect(fragment.width, mark.width);
        expect(fragment.text, mark.text);
        expect(fragment.image, mark.image);
        expect(fragment.fontSize, mark.fontSize);
        expect(fragment.textWidth, mark.textWidth);
        expect(fragment.bold, mark.bold);
      }
      expect(result[0].pressures.last, closeTo(.4, 1e-9));
      expect(result[1].pressures.first, closeTo(.8, 1e-9));
      expect(result[0].pressures.first, closeTo(.2, 1e-9));
      expect(result[1].pressures.last, closeTo(1, 1e-9));
      expect(result[0].timestampsMs, [100, 150]);
      expect(result[1].timestampsMs, [250, 300]);
      expect(result[0].tilts.first, closeTo(0, 1e-9));
      expect(result[0].tilts.last, closeTo(15, 1e-9));
      expect(result[1].tilts.first, closeTo(45, 1e-9));
      expect(result[1].tilts.last, closeTo(60, 1e-9));
      expect(mark.points, hasLength(3));
      expect(mark.pressures, [.2, .6, 1]);
      expect(mark.timestampsMs, [100, 200, 300]);
      expect(mark.tilts, [0, 30, 60]);
    });
  });
}
