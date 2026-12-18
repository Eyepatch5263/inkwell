import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'models.dart';
import 'design.dart';
import 'canvas_painter.dart';
import 'marketplace.dart';
import 'templates.dart';
export 'canvas_painter.dart' show PagePainter;

class Editor extends StatefulWidget {
  final Notebook note;
  final Future<void> Function() onSave;
  const Editor({super.key, required this.note, required this.onSave});
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  int page = 0, color = 0xFF402C24;
  double width = 3;
  String tool = 'Pen', mode = 'Canvas', status = 'Saved on device';
  bool stylusOnly = false, busy = false;
  Mark? active, selected;
  Offset? previous;
  final capture = GlobalKey();
  final transform = TransformationController();
  late final TextEditingController body, title;
  final List<List<Mark>> undo = [], redo = [];
  Sheet get sheet => widget.note.pages[page];
  final palette = [
    0xFF402C24,
    0xFFA75036,
    0xFFE28D78,
    0xFF57A28C,
    0xFF6B9ED5,
    0xFFE7BE57,
  ];
  final tools = <String, IconData>{
    'Pen': Icons.edit_outlined,
    'Pencil': Icons.draw_outlined,
    'Highlighter': Icons.border_color_outlined,
    'Eraser': Icons.auto_fix_normal,
    'Select': Icons.near_me_outlined,
    'Line': Icons.horizontal_rule,
    'Arrow': Icons.north_east,
    'Rectangle': Icons.crop_square,
    'Ellipse': Icons.circle_outlined,
    'Table': Icons.table_chart_outlined,
    'Text': Icons.text_fields,
    'Sticky': Icons.sticky_note_2_outlined,
    'Tape': Icons.view_agenda_outlined,
    'Image': Icons.image_outlined,
    'Pan': Icons.pan_tool_outlined,
  };
  @override
  void initState() {
    super.initState();
    body = TextEditingController(text: widget.note.body);
    title = TextEditingController(text: widget.note.title);
  }

  @override
  void dispose() {
    body.dispose();
    title.dispose();
    transform.dispose();
    super.dispose();
  }

  Future<void> save() async {
    widget.note.updated = DateTime.now();
    if (mounted) setState(() => status = 'Saving…');
    try {
      await widget.onSave();
      if (mounted) setState(() => status = 'Saved on device');
    } catch (e) {
      if (mounted) setState(() => status = 'Save failed — export a backup');
    }
  }

  void snapshot() {
    undo.add(sheet.marks.map((m) => m.copy()).toList());
    if (undo.length > 60) undo.removeAt(0);
    redo.clear();
  }

  void history(bool back) {
    final from = back ? undo : redo, to = back ? redo : undo;
    if (from.isEmpty) return;
    setState(() {
      to.add(sheet.marks.map((m) => m.copy()).toList());
      sheet.marks = from.removeLast();
      selected = null;
    });
    save();
  }

  void changePage(int p) {
    setState(() {
      page = p;
      selected = null;
      undo.clear();
      redo.clear();
      transform.value = Matrix4.identity();
    });
  }

  Future<void> insertText(Offset p) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tool == 'Sticky' ? 'Add a sticky note' : 'Add text'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'What’s on your mind?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok == true && c.text.trim().isNotEmpty && mounted) {
      snapshot();
      setState(
        () => sheet.marks.add(Mark(tool, color, width, [p], text: c.text)),
      );
      save();
    }
    c.dispose();
  }

  Future<void> insertImage() async {
    try {
      final r = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (r == null) return;
      final bytes = r.files.single.bytes;
      if (bytes == null) return;
      if (bytes.length > 8 * 1024 * 1024) {
        throw Exception('Choose an image smaller than 8 MB.');
      }
      final codec = await ui.instantiateImageCodec(bytes);
      codec.dispose();
      snapshot();
      setState(
        () => sheet.marks.add(
          Mark('Image', color, width, [
            const Offset(80, 100),
          ], image: base64Encode(bytes)),
        ),
      );
      save();
    } catch (e) {
      notify('Image could not be added: $e');
    }
  }

  void notify(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Rect bounds(Mark m) {
    if (['Text', 'Sticky', 'Image'].contains(m.tool)) {
      return m.points.first &
          Size(
            m.tool == 'Image' ? 240 : 220,
            m.tool == 'Image'
                ? 180
                : m.tool == 'Sticky'
                ? 160
                : 100,
          );
    }
    final xs = m.points.map((p) => p.dx), ys = m.points.map((p) => p.dy);
    return Rect.fromLTRB(
      xs.reduce((a, b) => a < b ? a : b),
      ys.reduce((a, b) => a < b ? a : b),
      xs.reduce((a, b) => a > b ? a : b),
      ys.reduce((a, b) => a > b ? a : b),
    ).inflate(12);
  }

  void down(PointerDownEvent e) {
    if (busy ||
        tool == 'Pan' ||
        (stylusOnly &&
            e.kind != ui.PointerDeviceKind.stylus &&
            e.kind != ui.PointerDeviceKind.invertedStylus)) {
      return;
    }
    final p = e.localPosition;
    if (['Text', 'Sticky'].contains(tool)) {
      insertText(p);
      return;
    }
    if (tool == 'Image') return;
    snapshot();
    if (tool == 'Select') {
      setState(() {
        selected = null;
        for (final m in sheet.marks.reversed) {
          if (bounds(m).contains(p)) {
            selected = m;
            break;
          }
        }
        previous = p;
      });
      return;
    }
    if (tool == 'Eraser') {
      erase(p);
      return;
    }
    setState(() {
      active = Mark(tool, color, width, [p], pressures: [pressure(e)]);
      sheet.marks.add(active!);
    });
  }

  void erase(Offset p) {
    setState(() => sheet.marks.removeWhere((m) => bounds(m).contains(p)));
  }

  double pressure(PointerEvent e) => e.kind == ui.PointerDeviceKind.stylus
      ? (e.pressure / (e.pressureMax == 0 ? 1 : e.pressureMax)).clamp(.15, 1.0)
      : 1.0;

  void move(PointerMoveEvent e) {
    if (busy ||
        tool == 'Pan' ||
        (stylusOnly &&
            e.kind != ui.PointerDeviceKind.stylus &&
            e.kind != ui.PointerDeviceKind.invertedStylus)) {
      return;
    }
    final p = e.localPosition;
    if (tool == 'Eraser') {
      erase(p);
      return;
    }
    if (tool == 'Select' && selected != null && previous != null) {
      setState(
        () => selected!.points = selected!.points
            .map((q) => q + p - previous!)
            .toList(),
      );
      previous = p;
      return;
    }
    if (active == null) return;
    setState(() {
      if (['Pen', 'Pencil', 'Highlighter'].contains(tool)) {
        active!.points.add(p);
        active!.pressures.add(pressure(e));
      } else {
        active!.points = [active!.points.first, p];
      }
    });
  }

  Future<void> exportPdf() async {
    setState(() {
      busy = true;
      mode = 'Canvas';
      selected = null;
    });
    final old = page;
    try {
      final doc = pw.Document();
      for (var i = 0; i < widget.note.pages.length; i++) {
        setState(() => page = i);
        await WidgetsBinding.instance.endOfFrame;
        await Future<void>.delayed(const Duration(milliseconds: 100));
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: 1.5);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        final image = pw.MemoryImage(data!.buffer.asUint8List());
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (_) =>
                pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
          ),
        );
      }
      if (widget.note.body.trim().isNotEmpty) {
        doc.addPage(
          pw.MultiPage(
            build: (_) => [
              pw.Header(level: 0, text: widget.note.title),
              pw.Paragraph(text: widget.note.body),
            ],
          ),
        );
      }
      await Printing.layoutPdf(
        onLayout: (_) async => doc.save(),
        name: '${widget.note.title}.pdf',
      );
    } catch (e) {
      notify('PDF export failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          page = old;
          busy = false;
        });
      }
    }
  }

  Future<void> importPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      if (result == null) return;
      setState(() => busy = true);
      final pages = <Sheet>[];
      await for (final raster in Printing.raster(
        result.files.single.bytes!,
        dpi: 85,
      )) {
        pages.add(
          Sheet(paper: 'Blank', background: base64Encode(await raster.toPng())),
        );
        if (pages.length >= 20) break;
      }
      if (pages.isEmpty) throw Exception('No readable pages');
      final start = widget.note.pages.length;
      setState(() {
        widget.note.pages.addAll(pages);
        mode = 'Canvas';
      });
      changePage(start);
      await save();
      notify('Imported ${pages.length} pages (maximum 20 per import).');
    } catch (e) {
      notify('PDF import unavailable or file unreadable: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> addTemplatePages() async {
    final template = await showModalBottomSheet<CanvasTemplate>(context:context,isScrollControlled:true,useSafeArea:true,showDragHandle:true,backgroundColor:cream,constraints:const BoxConstraints(maxWidth:1000),builder:(ctx)=>SizedBox(height:MediaQuery.sizeOf(ctx).height*.88,child:CanvasMarketplace(onUse:(t)=>Navigator.pop(ctx,t))));
    if(template==null||!mounted)return;
    final start=widget.note.pages.length;
    setState((){widget.note.pages.addAll(template.createPages());widget.note.templateId??=template.id;mode='Canvas';});
    changePage(start);
    await save();
  }

  Widget button(
    String tip,
    IconData icon,
    VoidCallback? action, {
    bool selected = false,
  }) => IconButton(
    tooltip: tip,
    onPressed: action,
    icon: Icon(icon, size: 21),
    style: IconButton.styleFrom(
      backgroundColor: selected ? peach : Colors.transparent,
      foregroundColor: selected ? ink : muted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(
        backgroundColor: cream,
        toolbarHeight: 72,
        title: TextField(
          controller: title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(
            isDense: true,
            filled: false,
            border: InputBorder.none,
          ),
          onChanged: (s) {
            widget.note.title = s;
            save();
          },
        ),
        actions: [
          button('Add template pages',Icons.dashboard_customize_outlined,busy?null:addTemplatePages),
          button(
            'Import PDF (up to 20 pages)',
            Icons.picture_as_pdf_outlined,
            busy ? null : importPdf,
          ),
          button(
            'Favorite',
            widget.note.favorite ? Icons.star : Icons.star_border,
            () {
              setState(() => widget.note.favorite = !widget.note.favorite);
              save();
            },
          ),
          button('Export PDF', Icons.ios_share, busy ? null : exportPdf),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: cream,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'Canvas',
                            label: Text('Canvas'),
                            icon: Icon(Icons.draw_outlined),
                          ),
                          ButtonSegment(
                            value: 'Notes',
                            label: Text('Notes'),
                            icon: Icon(Icons.notes),
                          ),
                        ],
                        selected: {mode},
                        onSelectionChanged: busy
                            ? null
                            : (s) => setState(() => mode = s.first),
                      ),
                    ),
                  ),
                ),
                if (MediaQuery.sizeOf(context).width > 650)
                  Text(
                    status,
                    style: const TextStyle(fontSize: 11, color: Colors.black45),
                  ),
                button(
                  'Undo',
                  Icons.undo,
                  undo.isEmpty ? null : () => history(true),
                ),
                button(
                  'Redo',
                  Icons.redo,
                  redo.isEmpty ? null : () => history(false),
                ),
              ],
            ),
          ),
          if (mode == 'Canvas') ...[
            Container(
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBF6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: hairline),
                boxShadow: [
                  BoxShadow(
                    color: ink.withValues(alpha: .04),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: tools.entries
                      .map(
                        (t) => button(
                          t.key,
                          t.value,
                          busy
                              ? null
                              : () {
                                  if (t.key == 'Image') {
                                    insertImage();
                                  } else {
                                    setState(() {
                                      tool = t.key;
                                      selected = null;
                                    });
                                  }
                                },
                          selected: tool == t.key,
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ...palette.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          onTap: () => setState(() => color = c),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: c == color
                                    ? Colors.white
                                    : Colors.transparent,
                                width: 3,
                              ),
                              boxShadow: c == color
                                  ? [
                                      BoxShadow(
                                        color: Color(c),
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 110,
                      child: Slider(
                        value: width,
                        min: 1,
                        max: 12,
                        onChanged: (v) => setState(() => width = v),
                      ),
                    ),
                    Text(
                      '${width.round()} px',
                      style: const TextStyle(fontSize: 11),
                    ),
                    const SizedBox(width: 16),
                    DropdownButton<String>(
                      value: sheet.paper,
                      underline: const SizedBox(),
                      items: ['Dots', 'Ruled', 'Grid', 'Blank', 'Cornell']
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(
                                v,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: busy
                          ? null
                          : (v) {
                              setState(() => sheet.paper = v!);
                              save();
                            },
                    ),
                    button(
                      'Stylus only / palm rejection',
                      Icons.gesture,
                      () => setState(() => stylusOnly = !stylusOnly),
                      selected: stylusOnly,
                    ),
                    button(
                      'Reset zoom',
                      Icons.fit_screen,
                      () =>
                          setState(() => transform.value = Matrix4.identity()),
                    ),
                    if (selected != null)
                      button(
                        'Delete selected object',
                        Icons.delete_outline,
                        () {
                          snapshot();
                          setState(() {
                            sheet.marks.remove(selected);
                            selected = null;
                          });
                          save();
                        },
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                color: const Color(0xFFF0E5D9),
                child: LayoutBuilder(
                  builder: (c, box) {
                    final scale = math
                        .min(
                          (box.maxWidth - 40) / 700,
                          (box.maxHeight - 40) / 990,
                        )
                        .clamp(.15, 1.0);
                    return InteractiveViewer(
                      transformationController: transform,
                      panEnabled: tool == 'Pan',
                      scaleEnabled: tool == 'Pan',
                      minScale: .25,
                      maxScale: 4,
                      constrained: true,
                      boundaryMargin: const EdgeInsets.all(200),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: SizedBox(
                            width: 700 * scale,
                            height: 990 * scale,
                            child: FittedBox(
                              alignment: Alignment.topLeft,
                              child: RepaintBoundary(
                                key: capture,
                                child: Listener(
                                  onPointerDown: down,
                                  onPointerMove: move,
                                  onPointerUp: (_) {
                                    active = null;
                                    previous = null;
                                    save();
                                  },
                                  onPointerCancel: (_) {
                                    active = null;
                                    previous = null;
                                    save();
                                  },
                                  child: SizedBox(
                                    width: 700,
                                    height: 990,
                                    child: Stack(
                                      children: [
                                        Positioned.fill(
                                          child: CustomPaint(
                                            painter: PagePainter(
                                              sheet,
                                              paperOnly: true,
                                            ),
                                          ),
                                        ),
                                        if (sheet.background != null)
                                          Positioned.fill(
                                            child: Image.memory(
                                              base64Decode(sheet.background!),
                                              fit: BoxFit.contain,
                                              gaplessPlayback: true,
                                            ),
                                          ),
                                        ...sheet.marks
                                            .where((m) => m.tool == 'Image')
                                            .map(
                                              (m) => Positioned(
                                                left: m.points.first.dx,
                                                top: m.points.first.dy,
                                                width: 240,
                                                height: 180,
                                                child: Image.memory(
                                                  base64Decode(m.image!),
                                                  fit: BoxFit.contain,
                                                  gaplessPlayback: true,
                                                ),
                                              ),
                                            ),
                                        Positioned.fill(
                                          child: CustomPaint(
                                            painter: PagePainter(
                                              sheet,
                                              marksOnly: true,
                                            ),
                                          ),
                                        ),
                                        if (selected != null)
                                          Positioned.fromRect(
                                            rect: bounds(selected!),
                                            child: IgnorePointer(
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                    color: const Color(
                                                      0xFFA75036,
                                                    ),
                                                    width: 1.5,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Container(
              color: cream,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Text(
                    tool,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (stylusOnly)
                    const Text(
                      ' · Stylus only',
                      style: TextStyle(fontSize: 10),
                    ),
                  const Spacer(),
                  button(
                    'Previous page',
                    Icons.chevron_left,
                    page > 0 && !busy ? () => changePage(page - 1) : null,
                  ),
                  Text(
                    '${page + 1} / ${widget.note.pages.length}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  button(
                    'Next page',
                    Icons.chevron_right,
                    page < widget.note.pages.length - 1 && !busy
                        ? () => changePage(page + 1)
                        : null,
                  ),
                  button(
                    'Add page',
                    Icons.note_add_outlined,
                    busy
                        ? null
                        : () {
                            setState(
                              () => widget.note.pages.add(sheet.blankCopy()),
                            );
                            changePage(widget.note.pages.length - 1);
                            save();
                          },
                  ),
                ],
              ),
            ),
          ] else
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 850),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: TextField(
                      controller: body,
                      expands: true,
                      maxLines: null,
                      minLines: null,
                      textAlignVertical: TextAlignVertical.top,
                      style: const TextStyle(fontSize: 18, height: 1.8),
                      decoration: const InputDecoration(
                        hintText: 'Let your thoughts unfold…',
                        contentPadding: EdgeInsets.all(24),
                      ),
                      onChanged: (v) {
                        widget.note.body = v;
                        save();
                      },
                    ),
                  ),
                ),
              ),
            ),
          if (busy) const LinearProgressIndicator(),
        ],
      ),
    ),
  );
}
