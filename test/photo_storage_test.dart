import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_items/services/photo_storage.dart';

void main() {
  test('選択した写真を管理フォルダへコピーして相対パスから解決できる', () async {
    final documents = await Directory.systemTemp.createTemp('photo_storage_');
    try {
      final source = File('${documents.path}/selected.png')
        ..writeAsBytesSync(base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/n1sAAAAASUVORK5CYII=',
        ));
      final storage = PhotoStorage(documentsDirectory: documents);

      final storedPath = await storage.save(source.path);
      final storedPhoto = await storage.resolve(storedPath);

      expect(storedPath, startsWith('item_photos/'));
      expect(storedPhoto, isNotNull);
      expect(storedPhoto!.existsSync(), isTrue);
      expect(storedPhoto.path, isNot(source.path));
      expect(storedPhoto.readAsBytesSync(), source.readAsBytesSync());
    } finally {
      await documents.delete(recursive: true);
    }
  });
}
