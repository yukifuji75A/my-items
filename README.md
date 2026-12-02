# マイアイテム

服やアクセサリーを写真・サイズ・ブランドなどと一緒に端末内へ記録する Flutter アプリです。Drift / SQLite を使い、オフラインで一覧・検索できます。

## 起動

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

初回のコード生成で `lib/data/database.g.dart` が作られます。写真は `image_picker` で撮影またはアルバムから選べます。撮影には実機が必要です。

## 主な機能

- アイテムの追加・編集・削除（写真、カテゴリ、ブランド、ショップ、サイズ、メモ）
- 親カテゴリとサブカテゴリで絞り込み
- ブランド・ショップ・カテゴリ・メモを横断するキーワード検索
- SQLite による端末内保存

## iOS の写真権限

`ios/Runner/Info.plist` に `NSCameraUsageDescription` と `NSPhotoLibraryUsageDescription` を追加してください。Android は image_picker の標準構成を使用します。
