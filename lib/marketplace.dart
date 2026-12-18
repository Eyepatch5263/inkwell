import 'package:material_ui/material_ui.dart';
import 'design.dart';
import 'models.dart';
import 'templates.dart';
import 'canvas_painter.dart';

class CanvasMarketplace extends StatefulWidget {
  final ValueChanged<CanvasTemplate> onUse;
  final Set<String> usedTemplates;
  const CanvasMarketplace({
    super.key,
    required this.onUse,
    this.usedTemplates = const {},
  });
  @override
  State<CanvasMarketplace> createState() => _CanvasMarketplaceState();
}

class _CanvasMarketplaceState extends State<CanvasMarketplace> {
  String discipline = 'All', query = '';
  bool savedOnly = false;
  final categories = [
    'All',
    'Engineering',
    'Medical',
    'CA',
    'Finance',
    'Law',
    'General',
  ];
  late final previews = {
    for (final template in canvasTemplates) template.id: template.createPages(),
  };
  Future<void> detail(CanvasTemplate template) async {
    final selected = await showModalBottomSheet<CanvasTemplate>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cream,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 850),
      builder: (_) =>
          TemplateDetails(template: template, pages: previews[template.id]!),
    );
    if (selected != null && mounted) widget.onUse(selected);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final items = canvasTemplates
        .where(
          (t) =>
              (discipline == 'All' || t.discipline == discipline) &&
              (!savedOnly || widget.usedTemplates.contains(t.id)) &&
              '${t.title} ${t.description} ${t.discipline}'
                  .toLowerCase()
                  .contains(query.toLowerCase()),
        )
        .toList();
    return LayoutBuilder(
      builder: (context, box) {
        final pad = wide ? 40.0 : 22.0;
        return CustomScrollView(
          key: const PageStorageKey('marketplace'),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 28, pad, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          size: 20,
                          color: terracotta,
                        ),
                        const SizedBox(width: 9),
                        const Text(
                          'CANVAS MARKETPLACE',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w800,
                            color: terracotta,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: peach.withValues(alpha: .45),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Text(
                            'FREE COLLECTION',
                            style: TextStyle(
                              fontSize: 7,
                              letterSpacing: .8,
                              fontWeight: FontWeight.w700,
                              color: terracotta,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),
                    Text.rich(
                      const TextSpan(
                        children: [
                          TextSpan(text: 'Made for the way\nyou '),
                          TextSpan(
                            text: 'think.',
                            style: TextStyle(
                              fontFamily: 'Editorial',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      style: TextStyle(
                        fontSize: wide ? 43 : 34,
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -1.5,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Purpose-built canvases for your field. Less setup, more understanding.',
                      style: TextStyle(fontSize: 12, height: 1.6, color: muted),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(19),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2E2D3),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Spark(size: 35, color: terracotta),
                          const SizedBox(width: 15),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '18 study packs. 36 thoughtful canvases.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'Preview every page. Add a pack. Make it yours.',
                                  style: TextStyle(fontSize: 10, color: muted),
                                ),
                              ],
                            ),
                          ),
                          if (wide)
                            const Text(
                              'AVAILABLE OFFLINE',
                              style: TextStyle(
                                fontSize: 8,
                                letterSpacing: 1,
                                color: terracotta,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      onChanged: (v) => setState(() => query = v),
                      decoration: const InputDecoration(
                        hintText: 'Search cases, calculations, revision…',
                        prefixIcon: Icon(Icons.search_rounded, size: 20),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: categories
                            .map(
                              (c) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  selected: discipline == c,
                                  label: Text(c),
                                  showCheckmark: false,
                                  onSelected: (_) =>
                                      setState(() => discipline = c),
                                  selectedColor: terracotta,
                                  backgroundColor: Colors.transparent,
                                  side: BorderSide(
                                    color: discipline == c
                                        ? terracotta
                                        : hairline,
                                  ),
                                  shape: const StadiumBorder(),
                                  labelStyle: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: discipline == c
                                        ? Colors.white
                                        : muted,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${items.length} ${items.length == 1 ? 'study pack' : 'study packs'}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.4,
                            ),
                          ),
                        ),
                        FilterChip(
                          label: const Text(
                            'In my library',
                            style: TextStyle(fontSize: 10),
                          ),
                          selected: savedOnly,
                          onSelected: (v) => setState(() => savedOnly = v),
                          showCheckmark: false,
                          avatar: Icon(
                            savedOnly ? Icons.bookmark : Icons.bookmark_outline,
                            size: 16,
                          ),
                          backgroundColor: Colors.transparent,
                          selectedColor: peach.withValues(alpha: .5),
                          side: const BorderSide(color: hairline),
                          shape: const StadiumBorder(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),
            if (items.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(42),
                  child: Center(
                    child: Text(
                      'No packs here yet. Try another field or search.',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, 36),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (c, i) => templateCard(items[i]),
                  childCount: items.length,
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: box.maxWidth < 360
                      ? 1
                      : ((box.maxWidth - pad * 2) / 225).floor().clamp(2, 4),
                  mainAxisExtent: 315,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 20,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget templateCard(CanvasTemplate t) {
    final tone = coverColors[categories.indexOf(t.discipline) % 4];
    return InkWell(
      onTap: () => detail(t),
      borderRadius: BorderRadius.circular(17),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBF6),
          border: Border.all(color: hairline),
          borderRadius: BorderRadius.circular(17),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 183,
              width: double.infinity,
              color: tone.withValues(alpha: .55),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: CoverArt(categories.indexOf(t.discipline)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(26, 16, 26, 0),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Transform.rotate(
                        angle: -.035,
                        child: AspectRatio(
                          aspectRatio: 700 / 990,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              boxShadow: [
                                BoxShadow(
                                  color: ink.withValues(alpha: .12),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: SheetPreview(sheet: previews[t.id]!.first),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBF6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        widget.usedTemplates.contains(t.id)
                            ? Icons.check_rounded
                            : t.icon,
                        size: 15,
                        color: terracotta,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.discipline.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 7,
                        color: terracotta,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      t.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.3,
                        height: 1.3,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${t.pages.length} canvases',
                            style: const TextStyle(fontSize: 9, color: muted),
                          ),
                        ),
                        const Text(
                          'Free',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: terracotta,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.north_east_rounded,
                          size: 13,
                          color: terracotta,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SheetPreview extends StatelessWidget {
  final Sheet sheet;
  const SheetPreview({super.key, required this.sheet});
  @override
  Widget build(BuildContext context) => ClipRect(
    child: FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 700,
        height: 990,
        child: CustomPaint(painter: PagePainter(sheet)),
      ),
    ),
  );
}

class TemplateDetails extends StatefulWidget {
  final CanvasTemplate template;
  final List<Sheet> pages;
  const TemplateDetails({
    super.key,
    required this.template,
    required this.pages,
  });
  @override
  State<TemplateDetails> createState() => _TemplateDetailsState();
}

class _TemplateDetailsState extends State<TemplateDetails> {
  int page = 0;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .88,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(widget.template.icon, size: 20, color: terracotta),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${widget.template.discipline.toUpperCase()} / FREE STUDY PACK',
                  style: const TextStyle(
                    fontSize: 9,
                    letterSpacing: 1,
                    color: terracotta,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close preview',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, size: 19),
              ),
            ],
          ),
          Text(
            widget.template.title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -.9,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            widget.template.description,
            style: const TextStyle(fontSize: 11, height: 1.5, color: muted),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFF0E5D9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: SheetPreview(sheet: widget.pages[page]),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous template page',
                onPressed: page > 0 ? () => setState(() => page--) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                '${page + 1} / ${widget.pages.length} · ${widget.template.pages[page].title}',
                style: const TextStyle(fontSize: 9, color: muted),
              ),
              IconButton(
                tooltip: 'Next template page',
                onPressed: page < widget.pages.length - 1
                    ? () => setState(() => page++)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const Text(
            'Write and draw over the layout. Your template stays in place.',
            style: TextStyle(fontSize: 10, color: muted),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.pop(context, widget.template),
              icon: const Icon(Icons.add, size: 19),
              label: Text('Use ${widget.pages.length}-page template'),
            ),
          ),
        ],
      ),
    ),
  );
}
