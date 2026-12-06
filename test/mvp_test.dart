import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_items/data/database.dart';
import 'package:my_items/main.dart';
import 'package:my_items/services/photo_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory tempDirectory;
  late PhotoStorage photoStorage;

  setUp(() async {
    database = AppDatabase(executor: NativeDatabase.memory());
    tempDirectory = await Directory.systemTemp.createTemp('my_items_test_');
    photoStorage = PhotoStorage(documentsDirectory: tempDirectory);
  });

  Future<void> showApp(
    WidgetTester tester, {
    Future<String?> Function(ImageSource source)? pickImage,
    PhotoStorage? storage,
    Future<ImageSource?> Function()? selectImageSource,
  }) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
      await database.close();
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(MyItemsApp(
      database: database,
      photoStorage: storage ?? photoStorage,
      pickImage: pickImage,
      selectImageSource: selectImageSource,
    ));
    await tester.pumpAndSettle();
  }

  Future<void> openNewItem(WidgetTester tester) async {
    await tester.tap(find.text('アイテムを追加'));
    await tester.pumpAndSettle();
  }

  Future<void> enterName(WidgetTester tester, String value) async {
    final field = find.byType(TextFormField).first;
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
  }

  Future<void> tapSave(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> saveNewItem(WidgetTester tester, String name) async {
    await openNewItem(tester);
    await enterName(tester, name);
    await tapSave(tester, 'アイテムを保存');
  }

  testWidgets('必須情報でアイテムを登録して一覧に表示する', (tester) async {
    await showApp(tester);
    await saveNewItem(tester, 'リネンジャケット');

    expect(find.text('リネンジャケット'), findsOneWidget);
    expect(await database.select(database.items).get(), hasLength(1));
  });

  testWidgets('アイテム名が空ならエラーになり保存されない', (tester) async {
    await showApp(tester);
    await openNewItem(tester);
    await tapSave(tester, 'アイテムを保存');

    expect(find.text('入力してください'), findsOneWidget);
    expect(await database.select(database.items).get(), isEmpty);
  });

  testWidgets('アプリを開き直しても登録済みアイテムが残る', (tester) async {
    final databaseFile = File('${tempDirectory.path}/persistent.sqlite');
    database = AppDatabase(executor: NativeDatabase(databaseFile));
    await showApp(tester);
    await saveNewItem(tester, '保存確認アイテム');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await database.close();
    database = AppDatabase(executor: NativeDatabase(databaseFile));

    final saved = await database.select(database.items).get();
    expect(saved, hasLength(1));
    expect(saved.single.name, '保存確認アイテム');
  });

  testWidgets('一覧から編集して同じアイテムを更新する', (tester) async {
    await showApp(tester);
    await saveNewItem(tester, '編集前');
    final item = find.text('編集前');
    await tester.ensureVisible(item);
    await tester.tap(item);
    await tester.pumpAndSettle();
    await enterName(tester, '編集後');
    await tapSave(tester, '変更を保存');

    expect(find.text('編集後'), findsOneWidget);
    expect(await database.select(database.items).get(), hasLength(1));
  });

  testWidgets('リスト表示からアイテムを削除できる', (tester) async {
    await showApp(tester);
    await saveNewItem(tester, '削除対象');
    await tester.tap(find.byIcon(Icons.view_list_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();

    expect(find.text('削除対象'), findsNothing);
    expect(await database.select(database.items).get(), isEmpty);
  });

  testWidgets('名前検索とカテゴリ絞り込みが一覧に反映される', (tester) async {
    await database.saveItem(ItemsCompanion.insert(
      name: '白いシャツ',
      category: '服',
      brand: const Value('Example'),
    ));
    await database.saveItem(ItemsCompanion.insert(
      name: '黒いバッグ',
      category: 'バッグ',
    ));
    await showApp(tester);

    await tester.enterText(find.byType(TextField).first, '白い');
    await tester.pumpAndSettle();
    expect(find.text('白いシャツ'), findsOneWidget);
    expect(find.text('黒いバッグ'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.text('バッグ'));
    await tester.pumpAndSettle();
    expect(find.text('黒いバッグ'), findsOneWidget);
    expect(find.text('白いシャツ'), findsNothing);
  });

  testWidgets('アルバムから選んだ写真が保存後も一覧に表示される', (tester) async {
    final source = File('${tempDirectory.path}/selected.png')
      ..writeAsBytesSync(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/n1sAAAAASUVORK5CYII=',
      ));
    final testPhotoStorage = _TestPhotoStorage(tempDirectory);
    ImageSource? selectedSource;
    await showApp(
      tester,
      storage: testPhotoStorage,
      selectImageSource: () async => ImageSource.gallery,
      pickImage: (imageSource) async {
        selectedSource = imageSource;
        return source.path;
      },
    );
    await openNewItem(tester);
    await tester.tap(find.text('写真を追加'));
    await tester.pump();
    await enterName(tester, '写真付きアイテム');
    await tapSave(tester, 'アイテムを保存');

    final saved = (await database.select(database.items).get()).single;
    expect(selectedSource, ImageSource.gallery);
    expect(saved.imagePath, startsWith('item_photos/'));
    final storedPhoto = await testPhotoStorage.resolve(saved.imagePath);
    expect(storedPhoto, isNotNull);
    expect(storedPhoto!.existsSync(), isTrue);
    expect(
        find.byWidgetPredicate((widget) =>
            widget is Image &&
            widget.image is FileImage &&
            (widget.image as FileImage).file.path == storedPhoto.path),
        findsOneWidget);
  });
}

class _TestPhotoStorage extends PhotoStorage {
  _TestPhotoStorage(this.documentsDirectory)
      : super(documentsDirectory: documentsDirectory);

  final Directory documentsDirectory;

  @override
  Future<String?> save(String? sourcePath) async {
    if (sourcePath == null) return null;
    final filename = File(sourcePath).uri.pathSegments.last;
    final directory = Directory('${documentsDirectory.path}/item_photos')
      ..createSync(recursive: true);
    File(sourcePath).copySync('${directory.path}/$filename');
    return 'item_photos/$filename';
  }

  @override
  Future<File?> resolve(String? storedPath) async {
    if (storedPath == null) return null;
    return File('${documentsDirectory.path}/$storedPath');
  }
}
