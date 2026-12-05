import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Stores item photos in an app-owned directory so picker temporary files are
/// never used as long-term database references.
class PhotoStorage {
  static const _directoryName = 'item_photos';
  static final _random = Random.secure();

  Future<Directory> _directory() async {
    final support = await getApplicationSupportDirectory();
    final directory = Directory(p.join(support.path, _directoryName));
    await directory.create(recursive: true);
    return directory;
  }

  Future<String?> save(String? sourcePath) async {
    if (sourcePath == null) return null;

    final source = File(sourcePath);
    if (!await source.exists()) {
      throw const FileSystemException('選択した写真が見つかりません。もう一度選択してください。');
    }

    final directory = await _directory();
    if (p.isWithin(directory.path, source.absolute.path)) {
      return source.path;
    }

    final name =
        '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 32)}${p.extension(sourcePath)}';
    final saved = await source.copy(p.join(directory.path, name));
    return saved.path;
  }

  Future<void> deleteIfManaged(String? path) async {
    if (path == null) return;

    final directory = await _directory();
    final file = File(path);
    if (p.isWithin(directory.path, file.absolute.path) && await file.exists()) {
      await file.delete();
    }
  }
}
