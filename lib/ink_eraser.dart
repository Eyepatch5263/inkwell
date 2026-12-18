import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'models.dart';

/// Removes the parts of [mark]'s point path covered by a swept circular eraser.
///
/// [start] and [end] describe the eraser centreline and [radius] is its radius,
/// all in document coordinates. Each path edge is clipped continuously against
/// the resulting capsule (the line segment swept by the eraser circle). Returned
/// marks are independent copies of [mark], preserving its serialized metadata.
///
/// The running time is O(mark.points.length); each edge requires a fixed number
/// of geometric operations. If there is no intersection, a single deep copy is
/// returned. A fully erased mark produces an empty list.
List<Mark> eraseStrokeSegment(
  Mark mark,
  Offset start,
  Offset end,
  double radius,
) {
  final points = mark.points;
  if (points.isEmpty) return <Mark>[];

  final eraserRadius = radius.isFinite ? math.max(0.0, radius).toDouble() : 0.0;
  final strokeHalfWidth =
      (mark.width.isFinite ? math.max(0.0, mark.width).toDouble() : 0.0) *
      switch (mark.tool) {
        'Highlighter' => 2.5,
        'Brush' => .815,
        'Fountain' => .625,
        'Calligraphy' => .56,
        'Pencil' => .5,
        _ => .5,
      };
  final safeRadius = eraserRadius + strokeHalfWidth;
  final pressureIsAligned = mark.pressures.length == points.length;
  final pressures = pressureIsAligned ? mark.pressures : null;
  final timestamps = mark.timestampsMs.length == points.length
      ? mark.timestampsMs
      : null;
  final tilts = mark.tilts.length == points.length ? mark.tilts : null;

  if (points.length == 1) {
    if (_distanceToSegmentSquared(points.first, start, end) <=
        safeRadius * safeRadius) {
      return <Mark>[];
    }
    return <Mark>[mark.copy()];
  }

  final fragments = <_Fragment>[];
  _Fragment? current;
  var intersected = false;

  for (var i = 0; i < points.length - 1; i++) {
    final p0 = points[i];
    final p1 = points[i + 1];
    final erased = _capsuleIntervals(p0, p1, start, end, safeRadius);
    if (erased.isNotEmpty) intersected = true;

    var cursor = 0.0;
    for (final interval in erased) {
      final lo = interval.$1.clamp(0.0, 1.0).toDouble();
      final hi = interval.$2.clamp(0.0, 1.0).toDouble();
      if (lo > cursor) {
        final keptHi = lo;
        current = _appendKeptInterval(
          current,
          fragments,
          p0,
          p1,
          cursor,
          keptHi,
          pressures == null ? null : pressures[i],
          pressures == null ? null : pressures[i + 1],
          timestamps == null ? null : timestamps[i],
          timestamps == null ? null : timestamps[i + 1],
          tilts == null ? null : tilts[i],
          tilts == null ? null : tilts[i + 1],
        );
      }
      if (hi > cursor) {
        // An erased interval separates the next retained piece from this one.
        current = null;
      }
      if (hi > cursor) cursor = hi;
    }

    if (cursor < 1.0) {
      current = _appendKeptInterval(
        current,
        fragments,
        p0,
        p1,
        cursor,
        1.0,
        pressures == null ? null : pressures[i],
        pressures == null ? null : pressures[i + 1],
        timestamps == null ? null : timestamps[i],
        timestamps == null ? null : timestamps[i + 1],
        tilts == null ? null : tilts[i],
        tilts == null ? null : tilts[i + 1],
      );
    } else {
      current = null;
    }
  }

  if (!intersected) return <Mark>[mark.copy()];

  return fragments
      .where((fragment) => fragment.points.isNotEmpty)
      .map((fragment) {
        final copy = mark.copy();
        copy.points = fragment.points;
        // Keep an empty pressure list for marks that did not have one. For a
        // misaligned source list, omit pressures rather than return invalid data.
        copy.pressures = pressures == null ? <double>[] : fragment.pressures;
        copy.timestampsMs = timestamps == null
            ? <int>[]
            : fragment.timestampsMs;
        copy.tilts = tilts == null ? <double>[] : fragment.tilts;
        return copy;
      })
      .toList(growable: false);
}

class _Fragment {
  final List<Offset> points = <Offset>[];
  final List<double> pressures = <double>[];
  final List<int> timestampsMs = <int>[];
  final List<double> tilts = <double>[];
}

_Fragment? _appendKeptInterval(
  _Fragment? current,
  List<_Fragment> fragments,
  Offset p0,
  Offset p1,
  double t0,
  double t1,
  double? pressure0,
  double? pressure1,
  int? timestamp0,
  int? timestamp1,
  double? tilt0,
  double? tilt1,
) {
  if (t1 <= t0) return current;

  final from = _lerpOffset(p0, p1, t0);
  final to = _lerpOffset(p0, p1, t1);
  final fromPressure = pressure0 == null || pressure1 == null
      ? null
      : _lerp(pressure0, pressure1, t0);
  final toPressure = pressure0 == null || pressure1 == null
      ? null
      : _lerp(pressure0, pressure1, t1);
  final fromTimestamp = timestamp0 == null || timestamp1 == null
      ? null
      : _lerp(timestamp0.toDouble(), timestamp1.toDouble(), t0).round();
  final toTimestamp = timestamp0 == null || timestamp1 == null
      ? null
      : _lerp(timestamp0.toDouble(), timestamp1.toDouble(), t1).round();
  final fromTilt = tilt0 == null || tilt1 == null
      ? null
      : _lerp(tilt0, tilt1, t0);
  final toTilt = tilt0 == null || tilt1 == null
      ? null
      : _lerp(tilt0, tilt1, t1);

  // Continuing at a shared endpoint avoids duplicate points across adjacent
  // original edges. If the endpoints differ, this is a new path fragment.
  if (current == null ||
      current.points.isEmpty ||
      current.points.last != from) {
    current = _Fragment();
    current.points.add(from);
    if (fromPressure != null) current.pressures.add(fromPressure);
    if (fromTimestamp != null) current.timestampsMs.add(fromTimestamp);
    if (fromTilt != null) current.tilts.add(fromTilt);
    fragments.add(current);
  }
  if (current.points.last != to) {
    current.points.add(to);
    if (toPressure != null) current.pressures.add(toPressure);
    if (toTimestamp != null) current.timestampsMs.add(toTimestamp);
    if (toTilt != null) current.tilts.add(toTilt);
  }
  return current;
}

List<(double, double)> _capsuleIntervals(
  Offset p0,
  Offset p1,
  Offset eraserStart,
  Offset eraserEnd,
  double radius,
) {
  final direction = eraserEnd - eraserStart;
  final directionLengthSquared = _dot(direction, direction);
  final strokeDirection = p1 - p0;
  final cuts = <double>[0.0, 1.0];

  if (directionLengthSquared > 0) {
    final projection0 =
        _dot(p0 - eraserStart, direction) / directionLengthSquared;
    final projectionDelta =
        _dot(strokeDirection, direction) / directionLengthSquared;
    if (projectionDelta != 0) {
      for (final boundary in const <double>[0.0, 1.0]) {
        final t = (boundary - projection0) / projectionDelta;
        if (t > 0 && t < 1) cuts.add(t);
      }
    }
  }
  cuts.sort();

  final intervals = <(double, double)>[];
  final radiusSquared = radius * radius;
  for (var i = 0; i < cuts.length - 1; i++) {
    final lo = cuts[i];
    final hi = cuts[i + 1];
    final mid = (lo + hi) / 2;
    final pointAtMid = _lerpOffset(p0, p1, mid);

    if (directionLengthSquared == 0) {
      _addQuadraticInterval(
        intervals,
        p0 - eraserStart,
        strokeDirection,
        radiusSquared,
        lo,
        hi,
      );
      continue;
    }

    final projection =
        _dot(pointAtMid - eraserStart, direction) / directionLengthSquared;
    if (projection <= 0) {
      _addQuadraticInterval(
        intervals,
        p0 - eraserStart,
        strokeDirection,
        radiusSquared,
        lo,
        hi,
      );
    } else if (projection >= 1) {
      _addQuadraticInterval(
        intervals,
        p0 - eraserEnd,
        strokeDirection,
        radiusSquared,
        lo,
        hi,
      );
    } else {
      final base = p0 - eraserStart;
      final basePerpendicular =
          base - direction * (_dot(base, direction) / directionLengthSquared);
      final velocityPerpendicular =
          strokeDirection -
          direction *
              (_dot(strokeDirection, direction) / directionLengthSquared);
      _addQuadraticInterval(
        intervals,
        basePerpendicular,
        velocityPerpendicular,
        radiusSquared,
        lo,
        hi,
      );
    }
  }

  intervals.sort((a, b) => a.$1.compareTo(b.$1));
  final merged = <(double, double)>[];
  for (final interval in intervals) {
    if (merged.isEmpty || interval.$1 > merged.last.$2 + 1e-12) {
      merged.add(interval);
    } else if (interval.$2 > merged.last.$2) {
      merged[merged.length - 1] = (merged.last.$1, interval.$2);
    }
  }
  return merged;
}

void _addQuadraticInterval(
  List<(double, double)> result,
  Offset base,
  Offset velocity,
  double radiusSquared,
  double lo,
  double hi,
) {
  // Solve |base + t * velocity|^2 <= radius^2, then clip to [lo, hi].
  final a = _dot(velocity, velocity);
  final b = 2 * _dot(base, velocity);
  final c = _dot(base, base) - radiusSquared;
  if (a == 0) {
    if (c <= 0) result.add((lo, hi));
    return;
  }

  var discriminant = b * b - 4 * a * c;
  if (discriminant < 0) {
    // Protect exact tangencies from tiny floating-point undershoot.
    if (discriminant > -1e-12 * (b * b + (4 * a * c).abs() + 1)) {
      discriminant = 0;
    } else {
      return;
    }
  }
  final root = math.sqrt(discriminant);
  final enter = (-b - root) / (2 * a);
  final exit = (-b + root) / (2 * a);
  final clippedEnter = math.max(lo, enter).toDouble();
  final clippedExit = math.min(hi, exit).toDouble();
  if (clippedEnter <= clippedExit) result.add((clippedEnter, clippedExit));
}

double _distanceToSegmentSquared(Offset point, Offset start, Offset end) {
  final direction = end - start;
  final lengthSquared = _dot(direction, direction);
  if (lengthSquared == 0) return _dot(point - start, point - start);
  final projection = (_dot(point - start, direction) / lengthSquared)
      .clamp(0.0, 1.0)
      .toDouble();
  final nearest = start + direction * projection;
  return _dot(point - nearest, point - nearest);
}

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

double _lerp(double a, double b, double t) => a + (b - a) * t;

Offset _lerpOffset(Offset a, Offset b, double t) {
  if (t <= 0) return a;
  if (t >= 1) return b;
  return Offset(_lerp(a.dx, b.dx, t), _lerp(a.dy, b.dy, t));
}
