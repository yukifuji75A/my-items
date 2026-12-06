import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'data/database.dart';
import 'services/photo_storage.dart';

void main() => runApp(const MyItemsApp());

const ink = Color(0xFF202521);
const muted = Color(0xFF858A83);
const canvas = Color(0xFFF7F7F3);
const green = Color(0xFF42634A);

class MyItemsApp extends StatelessWidget {
  const MyItemsApp({
    super.key,
    this.database,
    this.photoStorage,
    this.pickImage,
    this.selectImageSource,
  });

  final AppDatabase? database;
  final PhotoStorage? photoStorage;
  final Future<String?> Function(ImageSource source)? pickImage;
  final Future<ImageSource?> Function()? selectImageSource;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'マイアイテム',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: canvas,
            colorScheme:
                ColorScheme.fromSeed(seedColor: green, surface: canvas),
            fontFamily: 'Arial',
            appBarTheme: const AppBarTheme(
                backgroundColor: canvas, foregroundColor: ink, elevation: 0)),
        home: InventoryScreen(
          database: database,
          photoStorage: photoStorage,
          pickImage: pickImage,
          selectImageSource: selectImageSource,
        ),
      );
}

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({
    super.key,
    this.database,
    this.photoStorage,
    this.pickImage,
    this.selectImageSource,
  });

  final AppDatabase? database;
  final PhotoStorage? photoStorage;
  final Future<String?> Function(ImageSource source)? pickImage;
  final Future<ImageSource?> Function()? selectImageSource;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  late final db = widget.database ?? AppDatabase();
  late final photoStorage = widget.photoStorage ?? PhotoStorage();
  final search = TextEditingController();
  String category = 'すべて';
  bool grid = true;
  final categories = const ['すべて', '服', 'バッグ', 'シューズ', 'アクセサリー'];

  @override
  void dispose() {
    search.dispose();
    db.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
              child: Row(children: [
                Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                        color: green, borderRadius: BorderRadius.circular(13)),
                    child: const Icon(Icons.checkroom_rounded,
                        color: Colors.white, size: 21)),
                const SizedBox(width: 11),
                const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('MY ITEMS',
                          style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 2,
                              color: muted,
                              fontWeight: FontWeight.w700)),
                      Text('マイアイテム',
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: ink))
                    ]),
                const Spacer(),
                IconButton(
                    onPressed: () => setState(() => grid = !grid),
                    icon: Icon(
                        grid
                            ? Icons.view_list_rounded
                            : Icons.grid_view_rounded,
                        color: ink)),
              ])),
          Padding(
              padding: const EdgeInsets.fromLTRB(22, 15, 22, 18),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('持ちものを、\nいつでも手元に。',
                        style: TextStyle(
                            fontSize: 28,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: ink,
                            letterSpacing: -1)),
                    const SizedBox(height: 7),
                    const Text('お買い物中も、クローゼットをすぐ確認。',
                        style: TextStyle(color: muted, fontSize: 13)),
                    const SizedBox(height: 18),
                    TextField(
                        controller: search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                            hintText: 'ブランド・アイテムを検索',
                            hintStyle:
                                const TextStyle(color: muted, fontSize: 14),
                            prefixIcon:
                                const Icon(Icons.search_rounded, color: muted),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 4),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(15),
                                borderSide: BorderSide.none))),
                  ])),
          SizedBox(
              height: 42,
              child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final c = categories[i];
                    final active = category == c;
                    return ChoiceChip(
                        label: Text(c),
                        selected: active,
                        onSelected: (_) => setState(() => category = c),
                        showCheckmark: false,
                        labelStyle: TextStyle(
                            color: active ? Colors.white : ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                        selectedColor: green,
                        backgroundColor: Colors.white,
                        side: BorderSide.none,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13)));
                  })),
          const SizedBox(height: 15),
          Expanded(
              child: StreamBuilder<List<Item>>(
                  stream: db.watchAll(),
                  builder: (context, snapshot) {
                    final all = snapshot.data ?? [];
                    final q = search.text.trim().toLowerCase();
                    final shown = all
                        .where((x) =>
                            (category == 'すべて' || x.category == category) &&
                            (q.isEmpty ||
                                '${x.name} ${x.brand ?? ''} ${x.shop ?? ''} ${x.category} ${x.subcategory ?? ''} ${x.note ?? ''}'
                                    .toLowerCase()
                                    .contains(q)))
                        .toList();
                    if (shown.isEmpty) {
                      return _EmptyState(hasItems: all.isNotEmpty, onAdd: _add);
                    }
                    return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                              padding: const EdgeInsets.fromLTRB(23, 5, 23, 12),
                              child: Row(children: [
                                const Text('MY COLLECTION',
                                    style: TextStyle(
                                        fontSize: 10,
                                        letterSpacing: 1.7,
                                        fontWeight: FontWeight.w700,
                                        color: muted)),
                                const Spacer(),
                                Text('${shown.length} ITEMS',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        letterSpacing: 1.2,
                                        color: muted))
                              ])),
                          Expanded(
                              child: grid
                                  ? GridView.builder(
                                      padding: const EdgeInsets.fromLTRB(
                                          20, 0, 20, 100),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: 2,
                                              crossAxisSpacing: 13,
                                              mainAxisSpacing: 14,
                                              childAspectRatio: .72),
                                      itemCount: shown.length,
                                      itemBuilder: (context, i) => _ItemCard(
                                          item: shown[i],
                                          photoStorage: photoStorage,
                                          onTap: () => _add(item: shown[i]),
                                          onDelete: () =>
                                              _deleteItem(shown[i].id)))
                                  : ListView.separated(
                                      padding: const EdgeInsets.fromLTRB(
                                          20, 0, 20, 100),
                                      itemCount: shown.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 10),
                                      itemBuilder: (context, i) => _ItemRow(
                                          item: shown[i],
                                          photoStorage: photoStorage,
                                          onTap: () => _add(item: shown[i]),
                                          onDelete: () =>
                                              _deleteItem(shown[i].id))))
                        ]);
                  })),
        ])),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: _add,
            backgroundColor: green,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('アイテムを追加',
                style: TextStyle(fontWeight: FontWeight.w600))),
      );

  Future<void> _add({Item? item}) async {
    await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: canvas,
        useSafeArea: true,
        builder: (_) => ItemForm(
            db: db,
            item: item,
            photoStorage: photoStorage,
            pickImage: widget.pickImage,
            selectImageSource: widget.selectImageSource));
  }

  Future<void> _deleteItem(int id) async {
    final item = await db.getItem(id);
    await db.deleteItem(id);
    try {
      await photoStorage.deleteIfManaged(item?.imagePath);
    } on FileSystemException {
      // The item is already deleted; a failed file cleanup can be retried later.
    }
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasItems, required this.onAdd});
  final bool hasItems;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.only(bottom: 50),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                    color: const Color(0xFFE8EDE6),
                    borderRadius: BorderRadius.circular(28)),
                child: const Icon(Icons.checkroom_outlined,
                    size: 36, color: green)),
            const SizedBox(height: 20),
            Text(hasItems ? '見つかりませんでした' : 'クローゼットを記録しよう',
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700, color: ink)),
            const SizedBox(height: 7),
            Text(hasItems ? '検索ワードやカテゴリを変えてみてください' : 'お気に入りのアイテムを写真で残せます',
                style: const TextStyle(fontSize: 12, color: muted)),
            if (!hasItems) ...[
              const SizedBox(height: 18),
              TextButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: const Text('最初のアイテムを登録'))
            ]
          ])));
}

class _ItemCard extends StatelessWidget {
  const _ItemCard(
      {required this.item,
      required this.photoStorage,
      required this.onTap,
      required this.onDelete});
  final Item item;
  final PhotoStorage photoStorage;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: Container(
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(18)),
          clipBehavior: Clip.antiAlias,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: Stack(fit: StackFit.expand, children: [
              _photo(item.imagePath, photoStorage: photoStorage),
              Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .91),
                          borderRadius: BorderRadius.circular(9)),
                      child: Text(item.subcategory ?? item.category,
                          style: const TextStyle(
                              fontSize: 10,
                              color: ink,
                              fontWeight: FontWeight.w600)))),
              Positioned(
                  right: 4,
                  top: 3,
                  child: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_horiz, color: ink),
                      onSelected: (_) => onDelete(),
                      itemBuilder: (_) => const [
                            PopupMenuItem(value: 'delete', child: Text('削除'))
                          ]))
            ])),
            Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 14)),
                      const SizedBox(height: 4),
                      Text(
                          [item.brand, item.size]
                                  .where((x) => x != null && x.isNotEmpty)
                                  .join(' · ')
                                  .isEmpty
                              ? item.category
                              : [item.brand, item.size]
                                  .where((x) => x != null && x.isNotEmpty)
                                  .join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: muted))
                    ]))
          ])));
}

class _ItemRow extends StatelessWidget {
  const _ItemRow(
      {required this.item,
      required this.photoStorage,
      required this.onTap,
      required this.onDelete});
  final Item item;
  final PhotoStorage photoStorage;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => ListTile(
      onTap: onTap,
      tileColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
              width: 52,
              height: 56,
              child: _photo(item.imagePath, photoStorage: photoStorage))),
      title:
          Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
          [item.brand, item.category, item.size]
              .where((x) => x != null && x.isNotEmpty)
              .join(' · '),
          maxLines: 1),
      trailing: IconButton(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline_rounded, color: muted)));
}

final _photoStorage = PhotoStorage();

Widget _missingPhoto() => Container(
      color: const Color(0xFFE9EDE7),
      child: const Center(
          child: Icon(Icons.checkroom_outlined,
              size: 38, color: Color(0xFF9AAA98))),
    );

Widget _photo(String? path, {PhotoStorage? photoStorage}) {
  if (path == null) return _missingPhoto();

  return FutureBuilder<File?>(
    future: (photoStorage ?? _photoStorage).resolve(path),
    builder: (context, snapshot) {
      final file = snapshot.data;
      if (snapshot.connectionState != ConnectionState.done || file == null) {
        return _missingPhoto();
      }
      return Image.file(
        file,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _missingPhoto(),
      );
    },
  );
}

class ItemForm extends StatefulWidget {
  const ItemForm({
    super.key,
    required this.db,
    this.item,
    this.photoStorage,
    this.pickImage,
    this.selectImageSource,
  });
  final AppDatabase db;
  final Item? item;
  final PhotoStorage? photoStorage;
  final Future<String?> Function(ImageSource source)? pickImage;
  final Future<ImageSource?> Function()? selectImageSource;
  @override
  State<ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<ItemForm> {
  final form = GlobalKey<FormState>();
  final picker = ImagePicker();
  late final photoStorage = widget.photoStorage ?? PhotoStorage();
  late final name = TextEditingController(text: widget.item?.name ?? '');
  late final brand = TextEditingController(text: widget.item?.brand ?? '');
  late final shop = TextEditingController(text: widget.item?.shop ?? '');
  late final size = TextEditingController(text: widget.item?.size ?? '');
  late final note = TextEditingController(text: widget.item?.note ?? '');
  late String category = widget.item?.category ?? '服';
  late String? subcategory = widget.item?.subcategory;
  late String? imagePath = widget.item?.imagePath;
  final subs = const {
    '服': ['トップス', 'ボトムス', 'アウター', 'ワンピース'],
    'バッグ': ['ショルダー', 'トート', 'バックパック'],
    'シューズ': ['スニーカー', 'ブーツ', 'パンプス'],
    'アクセサリー': ['ジュエリー', '帽子', 'ベルト']
  };

  @override
  void dispose() {
    for (final c in [name, brand, shop, size, note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> pick(ImageSource source) async {
    final selectedPath = widget.pickImage != null
        ? await widget.pickImage!(source)
        : (await picker.pickImage(
                source: source, imageQuality: 85, maxWidth: 1400))
            ?.path;
    if (selectedPath != null) setState(() => imagePath = selectedPath);
  }

  Future<void> choosePhoto() async {
    if (widget.selectImageSource case final selectSource?) {
      final source = await selectSource();
      if (source != null) await pick(source);
      return;
    }
    await showModalBottomSheet(
        context: context,
        builder: (_) => SafeArea(
                child: Wrap(children: [
              ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('カメラで撮影'),
                  onTap: () {
                    Navigator.pop(context);
                    pick(ImageSource.camera);
                  }),
              ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('アルバムから選択'),
                  onTap: () {
                    Navigator.pop(context);
                    pick(ImageSource.gallery);
                  })
            ])));
  }

  @override
  Widget build(BuildContext context) => Padding(
      padding: EdgeInsets.only(
          left: 22,
          right: 22,
          top: 12,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 18),
      child: Form(
          key: form,
          child: SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Center(
                    child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                            color: const Color(0xFFD8DCD5),
                            borderRadius: BorderRadius.circular(4)))),
                const SizedBox(height: 20),
                Row(children: [
                  Text(widget.item == null ? 'アイテムを登録' : 'アイテムを編集',
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: ink)),
                  const Spacer(),
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close))
                ]),
                const SizedBox(height: 14),
                GestureDetector(
                    onTap: choosePhoto,
                    child: Container(
                        height: 170,
                        width: double.infinity,
                        decoration: BoxDecoration(
                            color: const Color(0xFFE9EDE7),
                            borderRadius: BorderRadius.circular(18)),
                        clipBehavior: Clip.antiAlias,
                        child: imagePath == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                    Icon(Icons.add_a_photo_outlined,
                                        color: green, size: 28),
                                    SizedBox(height: 8),
                                    Text('写真を追加',
                                        style: TextStyle(
                                            color: green,
                                            fontWeight: FontWeight.w600)),
                                    SizedBox(height: 3),
                                    Text('カメラまたはアルバムから',
                                        style: TextStyle(
                                            color: muted, fontSize: 11))
                                  ])
                            : _photo(imagePath, photoStorage: photoStorage))),
                const SizedBox(height: 17),
                _field('アイテム名 *', name, hint: '例：リネンジャケット', required: true),
                Row(children: [
                  Expanded(
                      child: _dropdown(
                          'カテゴリ',
                          category,
                          subs.keys.toList(),
                          (v) => setState(() {
                                category = v!;
                                subcategory = null;
                              }))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _dropdown('サブカテゴリ', subcategory, subs[category]!,
                          (v) => setState(() => subcategory = v)))
                ]),
                Row(children: [
                  Expanded(child: _field('ブランド', brand, hint: '例：MUJI')),
                  const SizedBox(width: 12),
                  Expanded(child: _field('サイズ', size, hint: '例：M / 24.5'))
                ]),
                _field('購入したショップ', shop, hint: '例：代官山店'),
                _field('メモ', note, hint: '素材や購入時期など', maxLines: 2),
                const SizedBox(height: 14),
                SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                        onPressed: _save,
                        style: FilledButton.styleFrom(
                            backgroundColor: green,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15))),
                        child: Text(widget.item == null ? 'アイテムを保存' : '変更を保存',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)))),
              ]))));

  Widget _field(String label, TextEditingController c,
          {String? hint, bool required = false, int maxLines = 1}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 13),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: muted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            TextFormField(
                controller: c,
                maxLines: maxLines,
                validator: required
                    ? (v) => v == null || v.trim().isEmpty ? '入力してください' : null
                    : null,
                decoration: InputDecoration(
                    hintText: hint,
                    hintStyle:
                        const TextStyle(color: Color(0xFFADB1AB), fontSize: 13),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: BorderSide.none)))
          ]));
  Widget _dropdown(String label, String? value, List<String> options,
          ValueChanged<String?> onChanged) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 13),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: muted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
                initialValue: value,
                isExpanded: true,
                decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(13),
                        borderSide: BorderSide.none)),
                items: options
                    .map((x) => DropdownMenuItem(
                        value: x,
                        child: Text(x,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13))))
                    .toList(),
                onChanged: onChanged)
          ]));
  Future<void> _save() async {
    if (!form.currentState!.validate()) return;

    String? savedPath;
    var itemSaved = false;
    try {
      savedPath = await photoStorage.save(imagePath);
      final data = ItemsCompanion.insert(
        name: name.text.trim(),
        category: category,
        subcategory: Value(subcategory),
        brand: Value(brand.text.trim().isEmpty ? null : brand.text.trim()),
        shop: Value(shop.text.trim().isEmpty ? null : shop.text.trim()),
        size: Value(size.text.trim().isEmpty ? null : size.text.trim()),
        note: Value(note.text.trim().isEmpty ? null : note.text.trim()),
        imagePath: Value(savedPath),
      );
      await widget.db.saveItem(data, id: widget.item?.id);
      itemSaved = true;

      if (widget.item?.imagePath != savedPath) {
        try {
          await photoStorage.deleteIfManaged(widget.item?.imagePath);
        } on FileSystemException {
          // The saved item remains valid even if cleanup of the old file fails.
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!itemSaved && savedPath != imagePath) {
        await photoStorage.deleteIfManaged(savedPath);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('写真を保存できませんでした。空き容量を確認してください。')),
        );
      }
    }
  }
}
