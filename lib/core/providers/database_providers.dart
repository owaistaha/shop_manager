import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../db/database.dart';

part 'database_providers.g.dart';

@riverpod
ShopDatabase database(Ref ref) {
  final db = ShopDatabase();
  ref.onDispose(db.close);
  return db;
}
