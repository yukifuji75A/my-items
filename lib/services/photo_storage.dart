import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Keeps item photos in app documents and stores paths relative to that folder.
class PhotoStorage {
  static const _directoryName = 'item_photos';
  static final _random = Random.secure();

  PhotoStorage({Directory? documentsDirectory})
      : _testDocumentsDirectory = documentsDirectory;

  final Directory? _testDocumentsDirectory;

  Future<List<Directory>> _managedDirectories() async {
    if (_testDocumentsDirectory case final directory?) {
      return [Directory(p.join(directory.path, _directoryName))];
    }
    final documents = await getApplicationDocumentsDirectory();
    final support = await getApplicationSupportDirectory();
    return [
      Directory(p.join(documents.path, _directoryName)),
      Directory(p.join(support.path, _directoryName)),
    ];
  }

  Future<Directory> _documentsPhotoDirectory() async {
    final documents =
        _testDocumentsDirectory ?? await getApplicationDocumentsDirectory();
    final directory = Directory(p.join(documents.path, _directoryName));
    await directory.create(recursive: true);
    return directory;
  }

  String _relativePath(String filename) => p.join(_directoryName, filename);

  Future<File?> resolve(String? storedPath) async {
    if (storedPath == null || storedPath.isEmpty) return null;

    final supplied = File(storedPath);
    if (p.isAbsolute(storedPath) && await supplied.exists()) {
      return supplied;
    }

    final directories = await _managedDirectories();
    final filename = p.basename(storedPath);
    for (final directory in directories) {
      final candidate = File(p.join(directory.path, filename));
      if (await candidate.exists()) return candidate;
    }
    return null;
  }

  Future<String?> save(String? sourcePath) async {
    if (sourcePath == null) return null;

    File source;
    if (p.isAbsolute(sourcePath)) {
      source = File(sourcePath);
      if (!await source.exists()) {
        final relocated = await resolve(sourcePath);
        if (relocated == null) {
          throw FileSystemException(
            '選択した写真が見つかりません。もう一度選択してください。',
            sourcePath,
          );
        }
        source = relocated;
      }
    } else {
      final resolved = await resolve(sourcePath);
      if (resolved == null) {
        throw FileSystemException(
          '保存済みの写真が見つかりません。もう一度選択してください。',
          sourcePath,
        );
      }
      source = resolved;
    }

    final directory = await _documentsPhotoDirectory();
    if (p.equals(source.parent.path, directory.path)) {
      return _relativePath(p.basename(source.path));
    }

    final name =
        '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 32)}${p.extension(source.path)}';
    await source.copy(p.join(directory.path, name));
    return _relativePath(name);
  }

  Future<void> deleteIfManaged(String? path) async {
    if (path == null || path.isEmpty) return;

    final directories = await _managedDirectories();
    final supplied = File(path);
    final isInCurrentManagedDirectory = directories.any(
      (directory) => p.isWithin(directory.path, supplied.absolute.path),
    );
    final looksLikeManagedPath = p.split(path).contains(_directoryName);
    if (p.isAbsolute(path) &&
        !isInCurrentManagedDirectory &&
        !looksLikeManagedPath) {
      return;
    }

    final file = await resolve(path);
    if (file != null && await file.exists()) await file.delete();
  }
}
