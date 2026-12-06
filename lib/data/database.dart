import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

class Items extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get subcategory => text().nullable()();
  TextColumn get brand => text().nullable()();
  TextColumn get shop => text().nullable()();
  TextColumn get size => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get imagePath => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [Items])
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor}) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  Stream<List<Item>> watchAll() =>
      (select(items)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<int> saveItem(ItemsCompanion item, {int? id}) async {
    if (id == null) return into(items).insert(item);
    await (update(items)..where((t) => t.id.equals(id))).write(item);
    return id;
  }

  Future<Item?> getItem(int id) =>
      (select(items)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> deleteItem(int id) =>
      (delete(items)..where((t) => t.id.equals(id))).go();
}

LazyDatabase _openConnection() => LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'my_items.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
