import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../utils/settings_store.dart';

part 'settings_provider.g.dart';

@riverpod
SettingsRepository settingsRepository(Ref ref) {
  return SettingsRepository();
}

@riverpod
class SettingsController extends _$SettingsController {
  @override
  Future<ShopSettings> build() async {
    return ref.watch(settingsRepositoryProvider).load();
  }

  Future<void> updateSettings(ShopSettings settings) async {
    state = const AsyncLoading();
    await ref.watch(settingsRepositoryProvider).save(settings);
    state = AsyncData(settings);
  }
}
