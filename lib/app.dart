import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'models.dart';
import 'editor.dart';
import 'workspace.dart';
import 'design.dart';

class InkwellApp extends StatelessWidget {
  const InkwellApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Inkwell',
    theme: inkwellTheme(),
    home: const Library(),
  );
}

class Library extends StatefulWidget {
  const Library({super.key});
  @override
  State<Library> createState() => _LibraryState();
}

class _LibraryState extends State<Library> {
  static const String _legacyStorageKey = 'inkwell.v1';
  static const String _indexStorageKey = 'inkwell.v2.index';
  static String _notebookStorageKey(String id) => 'inkwell.v2.notebook.$id';

  List<Notebook> notes = [];
  String section = 'All notes', query = '', sort = 'Recent';
  bool ready = false;
  String? error;
  Future<void> pending = Future.value();
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final index = p.getString(_indexStorageKey);
      if (index != null) {
        final ids = (jsonDecode(index) as List).cast<String>();
        final restored = <Notebook>[];
        for (final id in ids) {
          final raw = p.getString(_notebookStorageKey(id));
          if (raw == null) throw StateError('Missing saved notebook: $id');
          restored.add(Notebook.fromJson(jsonDecode(raw)));
        }
        notes = restored;
      } else {
        final raw = p.getString(_legacyStorageKey);
        notes = raw == null
            ? [
                Notebook(
                  id: 'welcome',
                  title: 'A little room for big ideas',
                  favorite: true,
                  body:
                      'Welcome to Inkwell.\n\nA quieter place to think, write, and make connections.\n\nOpen the canvas to sketch your next idea.',
                ),
                Notebook(
                  id: 'design',
                  title: 'Design things that feel good',
                  folder: 'Work',
                  color: 0xFFE5A46E,
                  body:
                      'The best interfaces give ideas space to breathe.\n\nExplore → Sketch → Refine',
                ),
                Notebook(
                  id: 'learning',
                  title: 'Things I’m learning',
                  folder: 'Study',
                  color: 0xFF74A79B,
                  body: 'Stay curious. Ask better questions. Connect the dots.',
                ),
              ]
            : (jsonDecode(raw) as List)
                  .map((j) => Notebook.fromJson(j))
                  .toList();
        if (raw != null) await _writeLibrary(p, removeLegacy: false);
      }
    } catch (e) {
      error = 'Could not read saved notes. Reload before making changes.';
    }
    if (mounted) setState(() => ready = true);
  }

  Future<void> save() {
    pending = pending.catchError((Object _) {}).then((_) async {
      final p = await SharedPreferences.getInstance();
      await _writeLibrary(p);
    });
    return pending;
  }

  Future<void> saveNotebook(Notebook notebook) {
    pending = pending.catchError((Object _) {}).then((_) async {
      final p = await SharedPreferences.getInstance();
      final encoded = jsonEncode(notebook.toJson());
      if (!await p.setString(_notebookStorageKey(notebook.id), encoded)) {
        throw Exception('Notebook storage failed');
      }
      final index = jsonEncode(notes.map((note) => note.id).toList());
      if (!await p.setString(_indexStorageKey, index)) {
        throw Exception('Notebook index storage failed');
      }
      await p.remove(_legacyStorageKey);
    });
    return pending;
  }

  Future<void> _writeLibrary(
    SharedPreferences p, {
    bool removeLegacy = true,
  }) async {
    final ids = notes.map((note) => note.id).toList();
    for (final note in notes) {
      if (!await p.setString(
        _notebookStorageKey(note.id),
        jsonEncode(note.toJson()),
      )) {
        throw Exception('Notebook storage failed');
      }
    }
    if (!await p.setString(_indexStorageKey, jsonEncode(ids))) {
      throw Exception('Notebook index storage failed');
    }
    final keep = ids.map(_notebookStorageKey).toSet();
    for (final key in p.getKeys().where(
      (key) => key.startsWith('inkwell.v2.notebook.') && !keep.contains(key),
    )) {
      await p.remove(key);
    }
    if (removeLegacy) await p.remove(_legacyStorageKey);
  }

  Future<void> persist() async {
    try {
      await save();
    } catch (e) {
      message('Saving failed. Export a backup before closing.');
    }
  }

  void message(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> open(Notebook n) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Editor(note: n, onSave: () => saveNotebook(n)),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> create() async {
    final title = TextEditingController();
    final cover = ValueNotifier<int>(0xFF7663DB);
    final folder = TextEditingController(
      text: ['All notes', 'Favorites', 'Trash', 'Marketplace'].contains(section)
          ? 'Personal'
          : section,
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Make space for an idea'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Notebook title'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: folder,
                decoration: const InputDecoration(labelText: 'Folder'),
              ),
              const SizedBox(height: 22),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'MAKE IT YOURS',
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.4,
                    color: muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<int>(
                valueListenable: cover,
                builder: (context, value, _) => Row(
                  children: [0xFF7663DB, 0xFFE5A46E, 0xFF74A79B, 0xFFDCE8B4]
                      .map(
                        (c) => Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => cover.value = c,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: coverColor(c),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: value == c ? ink : Colors.transparent,
                                  width: 1.5,
                                ),
                              ),
                              child: value == c
                                  ? const Icon(Icons.check_rounded, size: 18)
                                  : null,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Create notebook'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final n = Notebook(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title.text.trim().isEmpty
            ? 'Untitled notebook'
            : title.text.trim(),
        folder: folder.text.trim().isEmpty ? 'Personal' : folder.text.trim(),
        color: cover.value,
      );
      setState(() => notes.insert(0, n));
      await persist();
      if (mounted) await open(n);
    }
    title.dispose();
    folder.dispose();
    cover.dispose();
  }

  Future<void> backup() async {
    try {
      await FilePicker.platform.saveFile(
        fileName: 'inkwell-backup.json',
        bytes: utf8.encode(jsonEncode(notes.map((n) => n.toJson()).toList())),
      );
    } catch (e) {
      message('Export failed: $e');
    }
  }

  Future<void> restore() async {
    try {
      final r = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (r == null) return;
      final imported = (jsonDecode(utf8.decode(r.files.single.bytes!)) as List)
          .map((j) => Notebook.fromJson(j))
          .toList();
      for (final n in imported) {
        n.id = '${DateTime.now().microsecondsSinceEpoch}_${n.id}';
      }
      setState(() => notes.addAll(imported));
      await persist();
    } catch (e) {
      message('That file is not a valid Inkwell backup.');
    }
  }

  @override
  Widget build(BuildContext context) => NotebookWorkspace(
    notes: notes,
    section: section,
    query: query,
    sort: sort,
    ready: ready,
    error: error,
    onSection: (v) => setState(() => section = v),
    onSearch: (v) => setState(() => query = v),
    onSort: (v) => setState(() => sort = v),
    onCreate: create,
    onBackup: backup,
    onImport: restore,
    onOpen: open,
    onUseTemplate: (template) async {
      final note = Notebook(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: template.title,
        folder: template.discipline,
        templateId: template.id,
        pages: template.createPages(),
        body: template.description,
        color: 0xFFE5A46E,
      );
      setState(() => notes.insert(0, note));
      await persist();
      if (mounted) await open(note);
    },
    onAction: (n, v) async {
      setState(() {
        if (v == 'Favorite') n.favorite = !n.favorite;
        if (v == 'Duplicate') notes.add(n.duplicate());
        if (v == 'Trash') n.trashed = true;
        if (v == 'Restore') n.trashed = false;
      });
      await persist();
    },
  );
}
