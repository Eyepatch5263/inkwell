import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show PointerHoverEvent;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'models.dart';
import 'design.dart';
import 'canvas_painter.dart';
import 'ink_eraser.dart';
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
  static const double pageWidth = 700;
  static const double pageHeight = 990;
  static const Set<String> _inkTools = {
    'Pen',
    'Ballpoint',
    'Fountain',
    'Calligraphy',
    'Pencil',
    'Brush',
    'Highlighter',
  };

  int page = 0, color = 0xFF402C24;
  double width = 3, eraserRadius = 16;
  String tool = 'Pen', mode = 'Canvas', eraserMode = 'Precision';
  bool busy = false, distractionFree = false, saveFailed = false;
  bool showToolSettings = true;
  Mark? active, selected;
  Offset? previous, lastErasePoint, eraserCursor;
  int? activePointer;
  String gestureTool = 'Pen';
  final capture = GlobalKey();
  final TransformationController transform = TransformationController();
  final ValueNotifier<int> liveRevision = ValueNotifier(0);
  final ValueNotifier<int> inkRevision = ValueNotifier(0);
  late final TextEditingController body, title;
  final List<List<Mark>> undo = [], redo = [];
  final Map<String, double> strokeWidths = {
    'Pen': 3,
    'Ballpoint': 2,
    'Fountain': 3.5,
    'Calligraphy': 4,
    'Pencil': 2,
    'Brush': 5,
    'Highlighter': 12,
  };
  final Set<int> _touchPointers = {};
  final Set<int> _stylusPointers = {};
  bool _draggedTowardNextPage = false;
  Timer? saveTimer;
  bool didInitialFit = false;
  Size viewportSize = Size.zero;

  Sheet get sheet => widget.note.pages[page];
  bool get isInkTool => _inkTools.contains(tool);

  final List<int> palette = const [
    0xFF402C24,
    0xFFA75036,
    0xFFE28D78,
    0xFF57A28C,
    0xFF6B9ED5,
    0xFFE7BE57,
  ];

  final Map<String, IconData> tools = const {
    'Pen': Icons.edit_outlined,
    'Ballpoint': Icons.edit,
    'Fountain': Icons.gesture,
    'Calligraphy': Icons.brush_outlined,
    'Pencil': Icons.draw_outlined,
    'Brush': Icons.brush,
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
    saveTimer?.cancel();
    body.dispose();
    title.dispose();
    transform.dispose();
    liveRevision.dispose();
    inkRevision.dispose();
    super.dispose();
  }

  Future<void> save() async {
    widget.note.updated = DateTime.now();
    try {
      await widget.onSave();
      if (saveFailed && mounted) setState(() => saveFailed = false);
    } catch (_) {
      if (mounted) setState(() => saveFailed = true);
    }
  }

  void scheduleSave({Duration delay = const Duration(milliseconds: 450)}) {
    saveTimer?.cancel();
    saveTimer = Timer(delay, () => save());
  }

  void snapshot() {
    undo.add(sheet.marks.map((mark) => mark.copy()).toList());
    if (undo.length > 60) undo.removeAt(0);
    redo.clear();
  }

  void history(bool back) {
    final from = back ? undo : redo;
    final to = back ? redo : undo;
    if (from.isEmpty) return;
    setState(() {
      to.add(sheet.marks.map((mark) => mark.copy()).toList());
      sheet.marks = from.removeLast();
      selected = null;
      inkRevision.value++;
    });
    save();
  }

  void changePage(int target) {
    if (target < 0 || target >= widget.note.pages.length) return;
    setState(() {
      page = target;
      selected = null;
      undo.clear();
      redo.clear();
      didInitialFit = false;
      transform.value = Matrix4.identity();
    });
  }

  void addPage() {
    final next = sheet.blankCopy();
    setState(() => widget.note.pages.add(next));
    changePage(widget.note.pages.length - 1);
    save();
  }

  Future<void> insertText(Offset point) async {
    final controller = TextEditingController();
    final sticky = tool == 'Sticky';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(sticky ? 'Add a sticky note' : 'Add text'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'What’s on your mind?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (accepted == true && controller.text.trim().isNotEmpty && mounted) {
      snapshot();
      setState(() {
        sheet.marks.add(
          Mark(tool, color, width, [point], text: controller.text.trim()),
        );
        inkRevision.value++;
      });
      save();
    }
    controller.dispose();
  }

  Future<void> insertImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null) return;
      final bytes = result.files.single.bytes;
      if (bytes == null) return;
      if (bytes.length > 8 * 1024 * 1024) {
        throw Exception('Choose an image smaller than 8 MB.');
      }
      final codec = await ui.instantiateImageCodec(bytes);
      codec.dispose();
      snapshot();
      setState(() {
        sheet.marks.add(
          Mark('Image', color, width, const [
            Offset(80, 100),
          ], image: base64Encode(bytes)),
        );
        inkRevision.value++;
      });
      save();
    } catch (error) {
      notify('Image could not be added: $error');
    }
  }

  void notify(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Rect bounds(Mark mark) {
    if (mark.points.isEmpty) return Rect.zero;
    if (['Text', 'Sticky', 'Image'].contains(mark.tool)) {
      return mark.points.first &
          Size(
            mark.tool == 'Image' ? 240 : 220,
            mark.tool == 'Image'
                ? 180
                : mark.tool == 'Sticky'
                ? 160
                : 100,
          );
    }
    final xs = mark.points.map((point) => point.dx);
    final ys = mark.points.map((point) => point.dy);
    return Rect.fromLTRB(
      xs.reduce(math.min),
      ys.reduce(math.min),
      xs.reduce(math.max),
      ys.reduce(math.max),
    ).inflate(math.max(mark.width, 8));
  }

  bool _isStylus(PointerEvent event) =>
      event.kind == ui.PointerDeviceKind.stylus ||
      event.kind == ui.PointerDeviceKind.invertedStylus;

  void down(PointerDownEvent event) {
    if (event.kind == ui.PointerDeviceKind.touch) {
      _touchPointers.add(event.pointer);
    }
    if (_isStylus(event)) _stylusPointers.add(event.pointer);
    if (busy || activePointer != null || !_isStylus(event) || tool == 'Pan') {
      return;
    }
    activePointer = event.pointer;
    final point = event.localPosition;
    gestureTool = event.kind == ui.PointerDeviceKind.invertedStylus
        ? 'Eraser'
        : tool;
    eraserCursor = gestureTool == 'Eraser' ? point : null;

    if (['Text', 'Sticky'].contains(tool)) {
      insertText(point);
      return;
    }
    if (tool == 'Image') return;

    snapshot();
    if (gestureTool == 'Select') {
      setState(() {
        selected = null;
        for (final mark in sheet.marks.reversed) {
          if (bounds(mark).contains(point)) {
            selected = mark;
            break;
          }
        }
        previous = point;
      });
      return;
    }
    if (gestureTool == 'Eraser') {
      lastErasePoint = point;
      eraseAlong(point, point);
      liveRevision.value++;
      return;
    }

    setState(() {
      active = Mark(
        gestureTool,
        color,
        width,
        [point],
        pressures: [pressure(event)],
        timestampsMs: [event.timeStamp.inMilliseconds],
        tilts: [event.tilt],
        inputKind: event.kind.name,
      );
      liveRevision.value++;
    });
  }

  void eraseAlong(Offset from, Offset to) {
    final sweep = Rect.fromPoints(from, to).inflate(eraserRadius);
    final updated = <Mark>[];
    for (final mark in sheet.marks) {
      if (!bounds(mark).inflate(eraserRadius).overlaps(sweep)) {
        updated.add(mark);
        continue;
      }
      final remaining = eraseStrokeSegment(mark, from, to, eraserRadius);
      final untouched =
          remaining.length == 1 &&
          remaining.single.points.length == mark.points.length &&
          List.generate(mark.points.length, (index) => index).every(
            (index) => remaining.single.points[index] == mark.points[index],
          );
      if (untouched) {
        updated.add(mark);
      } else if (eraserMode == 'Precision') {
        updated.addAll(remaining);
      }
    }
    sheet.marks = updated;
    if (selected != null && !sheet.marks.contains(selected)) selected = null;
    inkRevision.value++;
  }

  double pressure(PointerEvent event) {
    if (!_isStylus(event) || event.pressureMax <= event.pressureMin) return 1;
    return ((event.pressure - event.pressureMin) /
            (event.pressureMax - event.pressureMin))
        .clamp(.15, 1.0)
        .toDouble();
  }

  void move(PointerMoveEvent event) {
    if (busy ||
        activePointer != event.pointer ||
        !_isStylus(event) ||
        tool == 'Pan') {
      return;
    }
    final point = event.localPosition;
    if (gestureTool == 'Eraser') {
      eraserCursor = point;
      final last = lastErasePoint ?? point;
      eraseAlong(last, point);
      lastErasePoint = point;
      liveRevision.value++;
      return;
    }
    if (gestureTool == 'Select' && selected != null && previous != null) {
      final delta = point - previous!;
      setState(() {
        selected!.points = selected!.points.map((p) => p + delta).toList();
        previous = point;
        liveRevision.value++;
      });
      return;
    }
    if (active == null) return;
    active!.points.add(point);
    active!.pressures.add(pressure(event));
    active!.timestampsMs.add(event.timeStamp.inMilliseconds);
    active!.tilts.add(event.tilt);
    liveRevision.value++;
  }

  void hover(PointerHoverEvent event) {
    if (!_isStylus(event) || tool != 'Eraser') return;
    eraserCursor = event.localPosition;
    liveRevision.value++;
  }

  void finishPointer(PointerEvent event) {
    _touchPointers.remove(event.pointer);
    _stylusPointers.remove(event.pointer);
    if (event.pointer != activePointer) return;
    activePointer = null;
    if (active != null) {
      sheet.marks.add(active!);
      active = null;
      inkRevision.value++;
    }
    previous = null;
    lastErasePoint = null;
    eraserCursor = null;
    gestureTool = tool;
    liveRevision.value++;
    setState(() {});
    saveTimer?.cancel();
    save();
  }

  Future<void> exportPdf() async {
    setState(() {
      busy = true;
      mode = 'Canvas';
      selected = null;
    });
    final oldPage = page;
    try {
      final document = pw.Document();
      for (var index = 0; index < widget.note.pages.length; index++) {
        setState(() {
          page = index;
          didInitialFit = false;
        });
        await WidgetsBinding.instance.endOfFrame;
        await Future<void>.delayed(const Duration(milliseconds: 60));
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.5);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final pageImage = pw.MemoryImage(data!.buffer.asUint8List());
        document.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (_) =>
                pw.Center(child: pw.Image(pageImage, fit: pw.BoxFit.contain)),
          ),
        );
      }
      if (widget.note.body.trim().isNotEmpty) {
        document.addPage(
          pw.MultiPage(
            build: (_) => [
              pw.Header(level: 0, text: widget.note.title),
              pw.Paragraph(text: widget.note.body),
            ],
          ),
        );
      }
      await Printing.layoutPdf(
        onLayout: (_) async => document.save(),
        name: '${widget.note.title}.pdf',
      );
    } catch (error) {
      notify('PDF export failed: $error');
    } finally {
      if (mounted) {
        setState(() {
          page = oldPage;
          didInitialFit = false;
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
      final firstPage = widget.note.pages.length;
      setState(() {
        widget.note.pages.addAll(pages);
        mode = 'Canvas';
      });
      changePage(firstPage);
      await save();
      notify('Imported ${pages.length} pages (maximum 20 per import).');
    } catch (error) {
      notify('PDF import unavailable or file unreadable: $error');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> addTemplatePages() async {
    final template = await showModalBottomSheet<CanvasTemplate>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: cream,
      constraints: const BoxConstraints(maxWidth: 1000),
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .88,
        child: CanvasMarketplace(
          onUse: (value) => Navigator.pop(context, value),
        ),
      ),
    );
    if (template == null || !mounted) return;
    final firstPage = widget.note.pages.length;
    setState(() {
      widget.note.pages.addAll(template.createPages());
      widget.note.templateId ??= template.id;
      mode = 'Canvas';
    });
    changePage(firstPage);
    await save();
  }

  Future<void> showDocumentInfo() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Document information'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: title,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Notebook title'),
                onChanged: (value) {
                  widget.note.title = value;
                  scheduleSave();
                },
              ),
              const SizedBox(height: 14),
              Text('${widget.note.pages.length} pages · Saved on this device'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _rememberZoom() {
    final matrix = transform.value;
    widget.note.zoomScale = matrix.getMaxScaleOnAxis().clamp(.25, 5).toDouble();
    if (viewportSize.width > 0 && viewportSize.height > 0) {
      widget.note.zoomX = matrix.entry(0, 3) / viewportSize.width;
      widget.note.zoomY = matrix.entry(1, 3) / viewportSize.height;
    }
    setState(() {});
    scheduleSave();
  }

  void _applyZoom(double scale, {Offset? anchor}) {
    if (viewportSize == Size.zero) return;
    final current = transform.value;
    final currentScale = current.getMaxScaleOnAxis();
    final point =
        anchor ?? Offset(viewportSize.width / 2, viewportSize.height / 2);
    final tx = current.entry(0, 3);
    final ty = current.entry(1, 3);
    final docX = (point.dx - tx) / currentScale;
    final docY = (point.dy - ty) / currentScale;
    final nextScale = scale.clamp(.25, 5).toDouble();
    final nextX = point.dx - docX * nextScale;
    final nextY = point.dy - docY * nextScale;
    transform.value = Matrix4.identity()
      ..translateByDouble(nextX, nextY, 0, 1)
      ..scaleByDouble(nextScale, nextScale, 1, 1);
    _rememberZoom();
  }

  void _fitCanvas({required bool widthOnly}) {
    if (viewportSize == Size.zero) return;
    final widthFit = (viewportSize.width - 28) / pageWidth;
    final heightFit = (viewportSize.height - 24) / pageHeight;
    final scale = (widthOnly ? widthFit : math.min(widthFit, heightFit))
        .clamp(.25, 5)
        .toDouble();
    final x = (viewportSize.width - pageWidth * scale) / 2;
    final y = (viewportSize.height - pageHeight * scale) / 2;
    transform.value = Matrix4.identity()
      ..translateByDouble(x, y, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    _rememberZoom();
  }

  void _resetZoom() => _fitCanvas(widthOnly: false);

  void _openPageNavigator() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: cream,
      constraints: const BoxConstraints(maxWidth: 760),
      builder: (context) => SizedBox(
        height: math.min(MediaQuery.sizeOf(context).height * .72, 620),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Text(
                    '${widget.note.pages.length} pages',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      addPage();
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add page'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                itemCount: widget.note.pages.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) => Material(
                  color: index == page
                      ? peach.withValues(alpha: .55)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: ListTile(
                    leading: SizedBox(
                      width: 40,
                      height: 56,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: FittedBox(
                          fit: BoxFit.fill,
                          child: SizedBox(
                            width: pageWidth,
                            height: pageHeight,
                            child: CustomPaint(
                              painter: PagePainter(widget.note.pages[index]),
                            ),
                          ),
                        ),
                      ),
                    ),
                    title: Text('Page ${index + 1}'),
                    subtitle: Text(widget.note.pages[index].paper),
                    trailing: PopupMenuButton<String>(
                      tooltip: 'Page options',
                      onSelected: (value) {
                        if (value == 'Duplicate') {
                          final copy = widget.note.pages[index].blankCopy()
                            ..marks = widget.note.pages[index].marks
                                .map((mark) => mark.copy())
                                .toList();
                          setState(
                            () => widget.note.pages.insert(index + 1, copy),
                          );
                          save();
                        } else if (value == 'Delete' &&
                            widget.note.pages.length > 1) {
                          setState(() => widget.note.pages.removeAt(index));
                          if (page >= widget.note.pages.length) {
                            changePage(widget.note.pages.length - 1);
                          } else if (index < page) {
                            changePage(page - 1);
                          }
                          save();
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'Duplicate',
                          child: Text('Duplicate page'),
                        ),
                        PopupMenuItem(
                          value: 'Delete',
                          child: Text('Delete page'),
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      changePage(index);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget button(
    String tooltip,
    IconData icon,
    VoidCallback? action, {
    bool selected = false,
    bool compact = false,
  }) => IconButton(
    tooltip: tooltip,
    onPressed: action,
    icon: Icon(icon, size: compact ? 19 : 21),
    visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
    style: IconButton.styleFrom(
      minimumSize: const Size(44, 44),
      backgroundColor: selected ? peach : Colors.transparent,
      foregroundColor: selected ? ink : muted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    ),
  );

  Widget _topBar() => Container(
    height: 54,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: const BoxDecoration(
      color: cream,
      border: Border(bottom: BorderSide(color: hairline, width: .7)),
    ),
    child: Row(
      children: [
        button(
          'Back to library',
          Icons.arrow_back_rounded,
          () => Navigator.maybePop(context),
          compact: true,
        ),
        const SizedBox(width: 3),
        button(
          'Document information',
          Icons.description_outlined,
          showDocumentInfo,
          compact: true,
        ),
        const SizedBox(width: 6),
        const Text(
          'inkwell',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.7),
        ),
        const Spacer(),
        if (saveFailed)
          const Tooltip(
            message: 'Saving failed. Export a backup before closing.',
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(
                Icons.cloud_off_outlined,
                size: 19,
                color: Color(0xFFB5422E),
              ),
            ),
          ),
        button(
          'Page thumbnails',
          Icons.grid_view_rounded,
          _openPageNavigator,
          compact: true,
        ),
        button(
          'Undo',
          Icons.undo_rounded,
          undo.isEmpty ? null : () => history(true),
          compact: true,
        ),
        button(
          'Redo',
          Icons.redo_rounded,
          redo.isEmpty ? null : () => history(false),
          compact: true,
        ),
        button(
          'Add page',
          Icons.note_add_outlined,
          busy ? null : addPage,
          compact: true,
        ),
        PopupMenuButton<String>(
          tooltip: 'More notebook actions',
          icon: const Icon(Icons.more_horiz_rounded, color: muted),
          onSelected: (value) {
            switch (value) {
              case 'Text notes':
                setState(() => mode = 'Notes');
              case 'Canvas':
                setState(() => mode = 'Canvas');
              case 'Add template pages':
                addTemplatePages();
              case 'Import PDF':
                importPdf();
              case 'Export PDF':
                exportPdf();
              case 'Favorite':
                setState(() => widget.note.favorite = !widget.note.favorite);
                save();
              case 'Distraction-free mode':
                setState(() => distractionFree = !distractionFree);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: mode == 'Canvas' ? 'Text notes' : 'Canvas',
              child: Text(
                mode == 'Canvas' ? 'Open typed notes' : 'Return to canvas',
              ),
            ),
            const PopupMenuItem(
              value: 'Add template pages',
              child: Text('Add template pages'),
            ),
            const PopupMenuItem(value: 'Import PDF', child: Text('Import PDF')),
            const PopupMenuItem(value: 'Export PDF', child: Text('Export PDF')),
            PopupMenuItem(
              value: 'Favorite',
              child: Text(
                widget.note.favorite ? 'Remove favorite' : 'Add favorite',
              ),
            ),
            PopupMenuItem(
              value: 'Distraction-free mode',
              child: Text(
                distractionFree ? 'Show toolbars' : 'Distraction-free mode',
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    ),
  );

  Future<void> _showStrokeWidth() async {
    if (!isInkTool) return;
    final selectedTool = tool;
    final maximum = selectedTool == 'Highlighter' || selectedTool == 'Brush'
        ? 22.0
        : 12.0;
    var value = width.clamp(.8, maximum).toDouble();
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: cream,
      builder: (context) => StatefulBuilder(
        builder: (context, updateSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$selectedTool stroke width',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Slider(
                value: value,
                min: .8,
                max: maximum,
                onChanged: (next) {
                  updateSheet(() => value = next);
                  setState(() {
                    width = next;
                    strokeWidths[selectedTool] = next;
                  });
                },
              ),
              Row(
                children: [
                  Text('${value.toStringAsFixed(value < 2 ? 1 : 0)} px'),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toolBar() => Container(
    height: 58,
    margin: const EdgeInsets.fromLTRB(8, 7, 8, 2),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFBF6),
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: hairline),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Row(
        children: tools.entries.map((entry) {
          return button(
            entry.key,
            entry.value,
            busy
                ? null
                : () {
                    if (entry.key == 'Image') {
                      insertImage();
                    } else {
                      setState(() {
                        tool = entry.key;
                        if (_inkTools.contains(entry.key)) {
                          width = strokeWidths[entry.key] ?? width;
                        }
                        selected = null;
                      });
                    }
                  },
            selected: tool == entry.key,
            compact: true,
          );
        }).toList()..addAll(isInkTool ? _inkToolbarControls() : const []),
      ),
    ),
  );

  List<Widget> _inkToolbarControls() => [
    const Padding(
      padding: EdgeInsets.symmetric(horizontal: 7),
      child: SizedBox(
        height: 28,
        child: VerticalDivider(width: 1, color: hairline),
      ),
    ),
    ...palette.map(_colorDot),
    const SizedBox(width: 2),
    button('Adjust stroke width for $tool', Icons.line_weight_rounded, () {
      _showStrokeWidth();
    }, compact: true),
    Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Text(
        '${width.toStringAsFixed(width < 2 ? 1 : 0)} px',
        style: const TextStyle(fontSize: 11, color: muted),
      ),
    ),
  ];

  Widget _colorDot(int value) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Tooltip(
      message: 'Ink color',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => setState(() => color = value),
        child: Container(
          width: 25,
          height: 25,
          decoration: BoxDecoration(
            color: Color(value),
            shape: BoxShape.circle,
            border: Border.all(
              color: value == color ? Colors.white : Colors.transparent,
              width: 3,
            ),
            boxShadow: value == color
                ? [BoxShadow(color: Color(value), spreadRadius: 1)]
                : null,
          ),
        ),
      ),
    ),
  );

  Widget _settingsBar() {
    if (!showToolSettings) {
      return Align(
        alignment: Alignment.centerLeft,
        child: button(
          'Show tool settings',
          Icons.tune_rounded,
          () => setState(() => showToolSettings = true),
          compact: true,
        ),
      );
    }
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          if (tool == 'Eraser') ...[
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Precision', label: Text('Partial')),
                ButtonSegment(value: 'Stroke', label: Text('Stroke')),
              ],
              selected: {eraserMode},
              showSelectedIcon: false,
              onSelectionChanged: (values) =>
                  setState(() => eraserMode = values.first),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.circle_outlined, size: 16, color: muted),
            SizedBox(
              width: 130,
              child: Slider(
                value: eraserRadius,
                min: 5,
                max: 48,
                onChanged: (value) => setState(() => eraserRadius = value),
              ),
            ),
            Text(
              '${eraserRadius.round()} px',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          ] else if (tool == 'Select') ...[
            const Text(
              'Tap a mark, then write-drag to move it',
              style: TextStyle(fontSize: 11, color: muted),
            ),
            if (selected != null) ...[
              const SizedBox(width: 8),
              button('Delete selected object', Icons.delete_outline, () {
                snapshot();
                setState(() {
                  sheet.marks.remove(selected);
                  selected = null;
                  inkRevision.value++;
                });
                save();
              }, compact: true),
            ],
          ] else ...[
            const Text(
              'Stylus writes · fingers navigate',
              style: TextStyle(fontSize: 11, color: muted),
            ),
          ],
          const SizedBox(width: 10),
          DropdownButton<String>(
            value: sheet.paper,
            underline: const SizedBox(),
            items:
                const [
                      'Blank',
                      'Ruled',
                      'Dots',
                      'Grid',
                      'Graph',
                      'Engineering',
                      'Cornell',
                      'Isometric',
                      'Music',
                      'Cream',
                      'Dark',
                    ]
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => sheet.paper = value);
              scheduleSave();
            },
          ),
          const Spacer(),
          button(
            'Collapse tool settings',
            Icons.expand_less_rounded,
            () => setState(() => showToolSettings = false),
            compact: true,
          ),
        ],
      ),
    );
  }

  Widget _zoomPageIndicator() => Material(
    color: const Color(0xFFFDF9F4).withValues(alpha: .96),
    elevation: 3,
    borderRadius: BorderRadius.circular(16),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            'Previous page',
            Icons.chevron_left,
            page > 0 ? () => changePage(page - 1) : null,
            compact: true,
          ),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _openPageNavigator,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Text(
                '${page + 1} / ${widget.note.pages.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          button(
            'Next page',
            Icons.chevron_right,
            page < widget.note.pages.length - 1
                ? () => changePage(page + 1)
                : null,
            compact: true,
          ),
          const SizedBox(width: 4),
          Container(width: 1, height: 25, color: hairline),
          button(
            'Zoom out',
            Icons.remove,
            () => _applyZoom(transform.value.getMaxScaleOnAxis() / 1.2),
            compact: true,
          ),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _showZoomMenu(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
              child: Text(
                '${(transform.value.getMaxScaleOnAxis() * 100).round()}%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          button(
            'Zoom in',
            Icons.add,
            () => _applyZoom(transform.value.getMaxScaleOnAxis() * 1.2),
            compact: true,
          ),
        ],
      ),
    ),
  );

  Future<void> _showZoomMenu() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: cream,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Zoom'),
              subtitle: Text(
                '${(transform.value.getMaxScaleOnAxis() * 100).round()}%',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.width_normal),
              title: const Text('Fit to width'),
              onTap: () => Navigator.pop(context, 'width'),
            ),
            ListTile(
              leading: const Icon(Icons.fit_screen),
              title: const Text('Fit page'),
              onTap: () => Navigator.pop(context, 'page'),
            ),
            ListTile(
              leading: const Icon(Icons.center_focus_strong),
              title: const Text('Reset zoom'),
              onTap: () => Navigator.pop(context, 'reset'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (choice == 'width') _fitCanvas(widthOnly: true);
    if (choice == 'page') _fitCanvas(widthOnly: false);
    if (choice == 'reset') _resetZoom();
  }

  void _onCanvasInteractionStart(ScaleStartDetails details) {
    _draggedTowardNextPage = false;
  }

  void _onCanvasInteractionUpdate(ScaleUpdateDetails details) {
    final canNavigateByTouch = _touchPointers.isNotEmpty;
    final canNavigateByStylus = tool == 'Pan' && _stylusPointers.isNotEmpty;
    if (!canNavigateByTouch && !canNavigateByStylus) return;

    final delta = details.focalPointDelta;
    final scale = transform.value.getMaxScaleOnAxis();
    if ((details.scale - 1).abs() < .005) _panViewportBy(delta, scale);

    if ((details.scale - 1).abs() < .005 && delta.dy < -2) {
      _draggedTowardNextPage = true;
    }
  }

  void _panViewportBy(Offset delta, double scale) {
    final matrix = transform.value;
    final minX = math.min(viewportSize.width - pageWidth * scale - 500, 500.0);
    final minY = math.min(
      viewportSize.height - pageHeight * scale - 500,
      500.0,
    );
    final x = (matrix.entry(0, 3) + delta.dx).clamp(minX, 500.0);
    final y = (matrix.entry(1, 3) + delta.dy).clamp(minY, 500.0);
    transform.value = Matrix4.identity()
      ..translateByDouble(x, y, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  void _onCanvasInteractionEnd(ScaleEndDetails details) {
    _rememberZoom();
    if (!_draggedTowardNextPage) return;
    _draggedTowardNextPage = false;

    final scale = transform.value.getMaxScaleOnAxis();
    final bottom = transform.value.entry(1, 3) + pageHeight * scale;
    if (bottom >= viewportSize.height - 32) return;

    widget.note.zoomY = 12 / viewportSize.height;
    if (page < widget.note.pages.length - 1) {
      changePage(page + 1);
      save();
    } else {
      addPage();
    }
  }

  Widget _canvas() => Expanded(
    child: ColoredBox(
      color: const Color(0xFFF0E5D9),
      child: LayoutBuilder(
        builder: (context, constraints) {
          viewportSize = Size(constraints.maxWidth, constraints.maxHeight);
          if (!didInitialFit &&
              viewportSize.width > 0 &&
              viewportSize.height > 0) {
            didInitialFit = true;
            final fit = ((viewportSize.width - 28) / pageWidth)
                .clamp(.25, 5)
                .toDouble();
            final scale = (widget.note.zoomScale ?? fit)
                .clamp(.25, 5)
                .toDouble();
            final x = widget.note.zoomScale == null
                ? (viewportSize.width - pageWidth * scale) / 2
                : widget.note.zoomX * viewportSize.width;
            final y = widget.note.zoomScale == null
                ? 12.0
                : widget.note.zoomY * viewportSize.height;
            transform.value = Matrix4.identity()
              ..translateByDouble(x, y, 0, 1)
              ..scaleByDouble(scale, scale, 1, 1);
          }
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onDoubleTap: () => _fitCanvas(widthOnly: false),
                  child: InteractiveViewer(
                    transformationController: transform,
                    panEnabled: false,
                    scaleEnabled: true,
                    minScale: .25,
                    maxScale: 5,
                    constrained: false,
                    boundaryMargin: const EdgeInsets.all(500),
                    onInteractionStart: _onCanvasInteractionStart,
                    onInteractionUpdate: _onCanvasInteractionUpdate,
                    onInteractionEnd: _onCanvasInteractionEnd,
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: down,
                      onPointerMove: move,
                      onPointerHover: hover,
                      onPointerUp: finishPointer,
                      onPointerCancel: finishPointer,
                      child: SizedBox(
                        width: pageWidth,
                        height: pageHeight,
                        child: RepaintBoundary(
                          key: capture,
                          child: Stack(
                            clipBehavior: Clip.hardEdge,
                            children: [
                              Positioned.fill(
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: PagePainter(
                                      sheet,
                                      paperOnly: true,
                                    ),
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
                                  .where(
                                    (mark) =>
                                        mark.tool == 'Image' &&
                                        mark.image != null &&
                                        mark.points.isNotEmpty,
                                  )
                                  .map(
                                    (mark) => Positioned(
                                      left: mark.points.first.dx,
                                      top: mark.points.first.dy,
                                      width: 240,
                                      height: 180,
                                      child: Image.memory(
                                        base64Decode(mark.image!),
                                        fit: BoxFit.contain,
                                        gaplessPlayback: true,
                                      ),
                                    ),
                                  ),
                              Positioned.fill(
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: PagePainter(
                                      sheet,
                                      marksOnly: true,
                                      revision: inkRevision.value,
                                      repaint: inkRevision,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: InteractionPainter(
                                      active: active,
                                      selection: selected == null
                                          ? null
                                          : bounds(selected!),
                                      eraserCursor: eraserCursor,
                                      eraserRadius: eraserRadius,
                                      revision: liveRevision,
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
              if (!distractionFree && mode == 'Canvas')
                Positioned(right: 12, bottom: 12, child: _zoomPageIndicator()),
              if (busy)
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: LinearProgressIndicator(),
                ),
            ],
          );
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: Column(
          children: [
            if (!distractionFree) _topBar(),
            if (mode == 'Canvas' && !distractionFree) _toolBar(),
            if (mode == 'Canvas' && !distractionFree) _settingsBar(),
            if (mode == 'Canvas')
              _canvas()
            else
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
                        onChanged: (value) {
                          widget.note.body = value;
                          scheduleSave();
                        },
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
