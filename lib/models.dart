import 'dart:convert';
import 'package:material_ui/material_ui.dart';

class Mark {
  String tool, text;
  int color;
  double width;
  double fontSize, textWidth;
  bool bold;
  List<Offset> points;
  List<double> pressures;
  List<int> timestampsMs;
  List<double> tilts;
  String inputKind;
  double opacity, smoothing, nibAngle, taper;
  bool pressureSensitive;
  String? image;
  Mark(
    this.tool,
    this.color,
    this.width,
    this.points, {
    this.text = '',
    this.image,
    this.fontSize = 18,
    this.textWidth = 200,
    this.bold = false,
    List<double>? pressures,
    List<int>? timestampsMs,
    List<double>? tilts,
    this.inputKind = 'stylus',
    this.opacity = 1,
    this.smoothing = .2,
    this.nibAngle = 45,
    this.taper = .12,
    this.pressureSensitive = true,
  }) : pressures = pressures ?? [],
       timestampsMs = timestampsMs ?? [],
       tilts = tilts ?? [];
  Map<String, dynamic> toJson() => {
    'tool': tool,
    'color': color,
    'width': width,
    'points': points.map((p) => [p.dx, p.dy]).toList(),
    'text': text,
    'image': image,
    'pressures': pressures,
    'timestampsMs': timestampsMs,
    'tilts': tilts,
    'inputKind': inputKind,
    'opacity': opacity,
    'smoothing': smoothing,
    'nibAngle': nibAngle,
    'taper': taper,
    'pressureSensitive': pressureSensitive,
    'fontSize': fontSize,
    'textWidth': textWidth,
    'bold': bold,
  };
  factory Mark.fromJson(Map<String, dynamic> j) => Mark(
    j['tool'],
    j['color'],
    (j['width'] as num).toDouble(),
    (j['points'] as List)
        .map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()))
        .toList(),
    text: j['text'] ?? '',
    image: j['image'],
    fontSize: (j['fontSize'] as num? ?? 18).toDouble(),
    textWidth: (j['textWidth'] as num? ?? 200).toDouble(),
    bold: j['bold'] ?? false,
    pressures: (j['pressures'] as List? ?? [])
        .map((v) => (v as num).toDouble())
        .toList(),
    timestampsMs: (j['timestampsMs'] as List? ?? [])
        .map((v) => (v as num).toInt())
        .toList(),
    tilts: (j['tilts'] as List? ?? [])
        .map((v) => (v as num).toDouble())
        .toList(),
    inputKind: j['inputKind'] ?? 'stylus',
    opacity: (j['opacity'] as num? ?? 1).toDouble(),
    smoothing: (j['smoothing'] as num? ?? .2).toDouble(),
    nibAngle: (j['nibAngle'] as num? ?? 45).toDouble(),
    taper: (j['taper'] as num? ?? .12).toDouble(),
    pressureSensitive: j['pressureSensitive'] ?? true,
  );
  Mark copy() => Mark.fromJson(toJson());
}

class Sheet {
  String paper;
  String? background;
  List<Mark> marks;
  List<Mark> guides;
  Sheet({
    this.paper = 'Dots',
    this.background,
    List<Mark>? marks,
    List<Mark>? guides,
  }) : marks = marks ?? [],
       guides = guides ?? [];
  Sheet blankCopy() =>
      Sheet(paper: paper, guides: guides.map((m) => m.copy()).toList());
  Map<String, dynamic> toJson() => {
    'paper': paper,
    'background': background,
    'marks': marks.map((m) => m.toJson()).toList(),
    'guides': guides.map((m) => m.toJson()).toList(),
  };
  factory Sheet.fromJson(Map<String, dynamic> j) => Sheet(
    paper: j['paper'],
    background: j['background'],
    marks: (j['marks'] as List).map((m) => Mark.fromJson(m)).toList(),
    guides: (j['guides'] as List? ?? []).map((m) => Mark.fromJson(m)).toList(),
  );
}

class Notebook {
  String id, title, folder, body;
  String? templateId;
  int color;
  bool favorite, trashed;
  DateTime updated;
  double? zoomScale;
  // Normalized viewport translation fractions, stable across window sizes.
  double zoomX, zoomY;
  List<Sheet> pages;
  Notebook({
    required this.id,
    required this.title,
    this.folder = 'Personal',
    this.body = '',
    this.templateId,
    this.color = 0xFF7663DB,
    this.favorite = false,
    this.trashed = false,
    DateTime? updated,
    this.zoomScale,
    this.zoomX = 0,
    this.zoomY = 0,
    List<Sheet>? pages,
  }) : updated = updated ?? DateTime.now(),
       pages = pages ?? [Sheet()];
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'folder': folder,
    'body': body,
    'templateId': templateId,
    'color': color,
    'favorite': favorite,
    'trashed': trashed,
    'updated': updated.toIso8601String(),
    'zoomScale': zoomScale,
    'zoomX': zoomX,
    'zoomY': zoomY,
    'pages': pages.map((p) => p.toJson()).toList(),
  };
  factory Notebook.fromJson(Map<String, dynamic> j) => Notebook(
    id: j['id'],
    title: j['title'],
    folder: j['folder'],
    body: j['body'],
    templateId: j['templateId'],
    color: j['color'],
    favorite: j['favorite'],
    trashed: j['trashed'],
    updated: DateTime.parse(j['updated']),
    zoomScale: (j['zoomScale'] as num?)?.toDouble(),
    zoomX: (j['zoomX'] as num? ?? 0).toDouble(),
    zoomY: (j['zoomY'] as num? ?? 0).toDouble(),
    pages: (j['pages'] as List).map((p) => Sheet.fromJson(p)).toList(),
  );
  Notebook duplicate() => Notebook.fromJson(jsonDecode(jsonEncode(toJson())))
    ..id = DateTime.now().microsecondsSinceEpoch.toString()
    ..title = '$title copy';
}
