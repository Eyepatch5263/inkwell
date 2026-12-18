import 'package:material_ui/material_ui.dart';
import 'models.dart';
import 'design.dart';
import 'templates.dart';
import 'marketplace.dart';

class NotebookWorkspace extends StatelessWidget {
  final List<Notebook> notes;
  final String section, query, sort;
  final bool ready;
  final String? error;
  final ValueChanged<String> onSection, onSearch, onSort;
  final VoidCallback onCreate, onBackup, onImport;
  final ValueChanged<Notebook> onOpen;
  final ValueChanged<CanvasTemplate> onUseTemplate;
  final void Function(Notebook, String) onAction;
  const NotebookWorkspace({
    super.key,
    required this.notes,
    required this.section,
    required this.query,
    required this.sort,
    required this.ready,
    this.error,
    required this.onSection,
    required this.onSearch,
    required this.onSort,
    required this.onCreate,
    required this.onBackup,
    required this.onImport,
    required this.onOpen,
    required this.onUseTemplate,
    required this.onAction,
  });
  List<String> get folders =>
      (notes.where((n) => !n.trashed).map((n) => n.folder).toSet().toList()
        ..sort());
  List<Notebook> get visible {
    final list = notes
        .where(
          (n) =>
              (section == 'Trash' ? n.trashed : !n.trashed) &&
              (section != 'Favorites' || n.favorite) &&
              (['All notes', 'Favorites', 'Trash'].contains(section) ||
                  n.folder == section) &&
              '${n.title} ${n.body} ${n.folder}'.toLowerCase().contains(
                query.toLowerCase(),
              ),
        )
        .toList();
    list.sort(
      (a, b) => sort == 'A–Z'
          ? a.title.compareTo(b.title)
          : b.updated.compareTo(a.updated),
    );
    return list;
  }

  Widget wordmark() => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Spark(size: 29),
      SizedBox(width: 10),
      Text(
        'inkwell',
        style: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.3,
        ),
      ),
      SizedBox(width: 3),
      Text('®', style: TextStyle(fontSize: 10)),
    ],
  );
  Widget menu() => PopupMenuButton<String>(
    tooltip: 'Backup and import',
    icon: const Icon(Icons.more_horiz_rounded, color: ink),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    onSelected: (v) => v == 'Export' ? onBackup() : onImport(),
    itemBuilder: (_) => ['Export', 'Import']
        .map(
          (v) => PopupMenuItem(
            value: v,
            child: Text('$v backup', style: const TextStyle(fontSize: 13)),
          ),
        )
        .toList(),
  );
  Widget sidebar(BuildContext context, {bool drawer = false}) {
    Widget item(String title, IconData icon, {int? count}) {
      final active = section == title;
      return Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Material(
          color: active ? terracotta : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: () {
              onSection(title);
              if (drawer) Navigator.pop(context);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Icon(icon, size: 19, color: active ? peach : muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: active ? Colors.white : ink,
                      ),
                    ),
                  ),
                  if (count != null)
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10,
                        color: active ? peach : muted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 230,
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBF6),
        border: Border(right: BorderSide(color: hairline)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 30, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              wordmark(),
              const SizedBox(height: 39),
              const Text(
                'YOUR WORKSPACE',
                style: TextStyle(
                  fontSize: 9,
                  color: muted,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              item(
                'All notes',
                Icons.grid_view_rounded,
                count: notes.where((n) => !n.trashed).length,
              ),
              item(
                'Favorites',
                Icons.star_border_rounded,
                count: notes.where((n) => n.favorite && !n.trashed).length,
              ),
              item(
                'Marketplace',
                Icons.storefront_outlined,
                count: canvasTemplates.length,
              ),
              const SizedBox(height: 30),
              const Text(
                'COLLECTIONS',
                style: TextStyle(
                  fontSize: 9,
                  color: muted,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: ListView(
                  children: folders
                      .asMap()
                      .entries
                      .map(
                        (e) => item(
                          e.value,
                          Icons.folder_outlined,
                          count: notes
                              .where((n) => n.folder == e.value && !n.trashed)
                              .length,
                        ),
                      )
                      .toList(),
                ),
              ),
              item('Trash', Icons.delete_outline_rounded),
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(top: 12, bottom: 22),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E6D8),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 17),
                    SizedBox(height: 10),
                    Text(
                      'Just you & your ideas.',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Private. Saved on this device.',
                      style: TextStyle(fontSize: 9, color: muted),
                    ),
                  ],
                ),
              ),
              const Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: peach,
                    child: Text(
                      'Y',
                      style: TextStyle(
                        color: terracotta,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Personal workspace',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.unfold_more, size: 17, color: muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final list = visible;
    return Scaffold(
      backgroundColor: cream,
      drawer: wide
          ? null
          : Drawer(
              child: Builder(builder: (ctx) => sidebar(ctx, drawer: true)),
            ),
      bottomNavigationBar: wide ? null : bottomBar(context),
      body: Row(
        children: [
          if (wide) sidebar(context),
          Expanded(
            child: SafeArea(
              bottom: false,
              child: !ready
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                  ? Center(child: Text(error!))
                  : section == 'Marketplace'
                  ? CanvasMarketplace(
                      onUse: onUseTemplate,
                      usedTemplates: notes
                          .where((n) => !n.trashed && n.templateId != null)
                          .map((n) => n.templateId!)
                          .toSet(),
                    )
                  : LayoutBuilder(
                      builder: (context, box) {
                        final pad = wide ? 40.0 : 22.0;
                        return CustomScrollView(
                          slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  pad,
                                  wide ? 24 : 20,
                                  pad,
                                  0,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        if (!wide)
                                          wordmark()
                                        else
                                          const Text(
                                            'Workspace  /  My library',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: muted,
                                            ),
                                          ),
                                        const Spacer(),
                                        if (wide)
                                          const Row(
                                            children: [
                                              Icon(
                                                Icons.circle,
                                                size: 6,
                                                color: Color(0xFFC57D4F),
                                              ),
                                              SizedBox(width: 7),
                                              Text(
                                                'On-device workspace',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: muted,
                                                ),
                                              ),
                                              SizedBox(width: 20),
                                            ],
                                          ),
                                        menu(),
                                        if (!wide)
                                          const CircleAvatar(
                                            radius: 17,
                                            backgroundColor: Color(0xFFF0DBC8),
                                            child: Text(
                                              'Y',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: terracotta,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    SizedBox(height: wide ? 38 : 29),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                section == 'All notes'
                                                    ? 'A SPACE FOR EVERYTHING YOU THINK'
                                                    : section.toUpperCase(),
                                                style: const TextStyle(
                                                  fontSize: 9,
                                                  color: muted,
                                                  letterSpacing: 1.8,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              Text.rich(
                                                TextSpan(
                                                  children: [
                                                    TextSpan(
                                                      text:
                                                          section == 'All notes'
                                                          ? 'Your ideas, '
                                                          : section ==
                                                                'Favorites'
                                                          ? 'Your favorite '
                                                          : section == 'Trash'
                                                          ? 'A second '
                                                          : '',
                                                    ),
                                                    TextSpan(
                                                      text:
                                                          section == 'All notes'
                                                          ? 'unfolded.'
                                                          : section ==
                                                                'Favorites'
                                                          ? 'thoughts.'
                                                          : section == 'Trash'
                                                          ? 'chance.'
                                                          : section,
                                                      style: const TextStyle(
                                                        fontFamily: 'Editorial',
                                                        fontWeight:
                                                            FontWeight.w400,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                style: TextStyle(
                                                  fontSize: wide ? 46 : 34,
                                                  height: 1.13,
                                                  letterSpacing: wide
                                                      ? -1.8
                                                      : -1.2,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              if (wide) ...[
                                                const SizedBox(height: 12),
                                                const Text(
                                                  'A thought, a sketch, a little spark. It all belongs here.',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: muted,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        if (wide)
                                          FilledButton.icon(
                                            onPressed: onCreate,
                                            icon: const Icon(
                                              Icons.add,
                                              size: 18,
                                            ),
                                            label: const Text('New notebook'),
                                          ),
                                      ],
                                    ),
                                    SizedBox(height: wide ? 28 : 23),
                                    if (wide &&
                                        query.isEmpty &&
                                        section == 'All notes') ...[
                                      Row(
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child: Container(
                                              height: 190,
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    26,
                                                    24,
                                                    14,
                                                    24,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: terracotta,
                                                borderRadius:
                                                    BorderRadius.circular(22),
                                              ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        const Text(
                                                          'MAKE SOMETHING YOURS',
                                                          style: TextStyle(
                                                            color: peach,
                                                            fontSize: 8,
                                                            letterSpacing: 1.8,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 13,
                                                        ),
                                                        const Text(
                                                          'Big things begin\nwith a little ink.',
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Editorial',
                                                            fontSize: 31,
                                                            height: 1.05,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                        const Spacer(),
                                                        InkWell(
                                                          onTap: onCreate,
                                                          child: const Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Text(
                                                                'Start a fresh page',
                                                                style: TextStyle(
                                                                  fontSize: 10,
                                                                  color: Colors
                                                                      .white,
                                                                ),
                                                              ),
                                                              SizedBox(
                                                                width: 10,
                                                              ),
                                                              Icon(
                                                                Icons
                                                                    .arrow_forward,
                                                                size: 15,
                                                                color: peach,
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                    width: 175,
                                                    child: PaperStack(),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          if (box.maxWidth >= 1000)
                                            const SizedBox(width: 20),
                                          Expanded(
                                            flex: 2,
                                            child: Container(
                                              height: 190,
                                              padding: const EdgeInsets.all(24),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF0DFC9),
                                                borderRadius:
                                                    BorderRadius.circular(22),
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Row(
                                                    children: [
                                                      Text(
                                                        'YOUR CREATIVE CORNER',
                                                        style: TextStyle(
                                                          fontSize: 8,
                                                          letterSpacing: 1.4,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: muted,
                                                        ),
                                                      ),
                                                      Spacer(),
                                                      Spark(size: 23),
                                                    ],
                                                  ),
                                                  const Spacer(),
                                                  Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.end,
                                                    children: [
                                                      Text(
                                                        notes
                                                            .where(
                                                              (n) => !n.trashed,
                                                            )
                                                            .length
                                                            .toString()
                                                            .padLeft(2, '0'),
                                                        style: const TextStyle(
                                                          fontSize: 48,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          height: 1,
                                                          letterSpacing: -3,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      const Padding(
                                                        padding:
                                                            EdgeInsets.only(
                                                              bottom: 6,
                                                            ),
                                                        child: Text(
                                                          'notebooks of\npossibility',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            color: muted,
                                                            height: 1.5,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 18),
                                                  const Text(
                                                    'Keep going. Your next idea is a good one.',
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      color: muted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 30),
                                    ],
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            onChanged: onSearch,
                                            decoration: const InputDecoration(
                                              hintText: 'Find a thought…',
                                              prefixIcon: Icon(
                                                Icons.search_rounded,
                                                size: 21,
                                              ),
                                              isDense: true,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            border: Border.all(color: hairline),
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          child: PopupMenuButton<String>(
                                            tooltip: 'Sort notebooks',
                                            initialValue: sort,
                                            onSelected: onSort,
                                            icon: const Icon(
                                              Icons.tune_rounded,
                                              size: 20,
                                            ),
                                            itemBuilder: (_) =>
                                                ['Recent', 'A–Z']
                                                    .map(
                                                      (v) => PopupMenuItem(
                                                        value: v,
                                                        child: Text(
                                                          v,
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 12,
                                                              ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: ['All notes', ...folders]
                                            .map(
                                              (f) => Padding(
                                                padding: const EdgeInsets.only(
                                                  right: 8,
                                                ),
                                                child: ChoiceChip(
                                                  label: Text(
                                                    f == 'All notes'
                                                        ? 'Everything'
                                                        : f,
                                                  ),
                                                  selected: section == f,
                                                  showCheckmark: false,
                                                  onSelected: (_) =>
                                                      onSection(f),
                                                  backgroundColor:
                                                      Colors.transparent,
                                                  selectedColor: terracotta,
                                                  side: BorderSide(
                                                    color: section == f
                                                        ? terracotta
                                                        : hairline,
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          30,
                                                        ),
                                                  ),
                                                  labelStyle: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: section == f
                                                        ? Colors.white
                                                        : muted,
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 8,
                                                      ),
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ),
                                    const SizedBox(height: 25),
                                    Row(
                                      children: [
                                        Text(
                                          section == 'All notes'
                                              ? 'Your notebooks'
                                              : section,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -.5,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF0E2D5),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            '${list.length}',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: muted,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          sort == 'Recent'
                                              ? 'Last edited'
                                              : 'A–Z',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: muted,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.south,
                                          size: 12,
                                          color: muted,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 18),
                                  ],
                                ),
                              ),
                            ),
                            if (list.isEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.all(50),
                                  child: Column(
                                    children: [
                                      const Spark(size: 45, color: muted),
                                      const SizedBox(height: 20),
                                      Text(
                                        query.isEmpty
                                            ? 'A little space for your next idea.'
                                            : 'No thoughts found. Try another search.',
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      TextButton(
                                        onPressed: onCreate,
                                        child: const Text('Create a notebook'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(pad, 0, pad, 36),
                              sliver: SliverGrid(
                                delegate: SliverChildBuilderDelegate(
                                  (c, i) => notebookCard(list[i], i, wide),
                                  childCount: list.length,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: wide
                                          ? ((box.maxWidth - pad * 2) / 210)
                                                .floor()
                                                .clamp(2, 5)
                                          : box.maxWidth < 350
                                          ? 1
                                          : 2,
                                      mainAxisExtent: wide ? 296 : 265,
                                      crossAxisSpacing: wide ? 22 : 14,
                                      mainAxisSpacing: 24,
                                    ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget bottomBar(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      height: 76,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: terracotta,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: ink.withValues(alpha: .12),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          navItem(
            'Library',
            Icons.grid_view_rounded,
            section == 'All notes',
            () => onSection('All notes'),
          ),
          navItem(
            'Favorites',
            Icons.star_border_rounded,
            section == 'Favorites',
            () => onSection('Favorites'),
          ),
          navItem(
            'Templates',
            Icons.storefront_outlined,
            section == 'Marketplace',
            () => onSection('Marketplace'),
          ),
          Builder(
            builder: (c) => navItem(
              'Folders',
              Icons.folder_outlined,
              ![
                'All notes',
                'Favorites',
                'Trash',
                'Marketplace',
              ].contains(section),
              () => Scaffold.of(c).openDrawer(),
            ),
          ),
          IconButton.filled(
            tooltip: 'New notebook',
            onPressed: onCreate,
            style: IconButton.styleFrom(
              backgroundColor: peach,
              foregroundColor: ink,
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(17),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 27),
          ),
        ],
      ),
    ),
  );
  Widget navItem(
    String label,
    IconData icon,
    bool active,
    VoidCallback action,
  ) => InkWell(
    onTap: action,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 21, color: active ? peach : const Color(0xFFE2B4A2)),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w600,
              color: active ? peach : const Color(0xFFE2B4A2),
            ),
          ),
        ],
      ),
    ),
  );
  Widget notebookCard(Notebook n, int index, bool wide) {
    final variant = n.color == 0xFFE5A46E
        ? 1
        : n.color == 0xFF74A79B
        ? 2
        : n.color % 4;
    final colors = [
      const Color(0xFFF2D8A5),
      const Color(0xFFF0CDB6),
      const Color(0xFFEADBBE),
      const Color(0xFFE5BDB7),
    ];
    final color = colors[variant];
    return InkWell(
      onTap: n.trashed ? null : () => onOpen(n),
      borderRadius: BorderRadius.circular(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: ink.withValues(alpha: .04),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: CoverArt(variant)),
                  ),
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 1,
                      color: Colors.white.withValues(alpha: .5),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(wide ? 21 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: ink.withValues(alpha: .18),
                                ),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                n.folder.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 7,
                                  letterSpacing: 1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (n.favorite)
                              const Icon(Icons.star_rounded, size: 15),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          n.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: wide ? 23 : 18,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.8,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Text(
                              'VOL. ${(index + 1).toString().padLeft(2, '0')}',
                              style: const TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.3,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.north_east_rounded, size: 17),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${n.pages.length} ${n.pages.length == 1 ? 'page' : 'pages'} · ${n.body.isEmpty ? 'Canvas' : 'Notes & canvas'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      updatedLabel(n.updated),
                      style: const TextStyle(fontSize: 9, color: muted),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 27,
                height: 34,
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  tooltip: 'Notebook options',
                  icon: const Icon(Icons.more_horiz, size: 18, color: muted),
                  onSelected: (v) => onAction(n, v),
                  itemBuilder: (_) =>
                      (n.trashed
                              ? ['Restore']
                              : ['Favorite', 'Duplicate', 'Trash'])
                          .map(
                            (v) => PopupMenuItem(
                              value: v,
                              child: Text(
                                v == 'Favorite' && n.favorite
                                    ? 'Unfavorite'
                                    : v,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String updatedLabel(DateTime date) {
    final d = DateTime.now().difference(date);
    return d.inMinutes < 1
        ? 'Just now'
        : d.inHours < 1
        ? '${d.inMinutes} min ago'
        : d.inDays < 1
        ? '${d.inHours} hours ago'
        : '${date.day}/${date.month}/${date.year}';
  }
}
