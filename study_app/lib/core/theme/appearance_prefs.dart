import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/providers.dart';

class ReduceTransparencyNotifier extends Notifier<bool> {
  static const _key = 'kandly_reduce_transparency';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_key) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    state = value;
    await ref.read(sharedPreferencesProvider).setBool(_key, value);
  }
}

final reduceTransparencyProvider =
    NotifierProvider<ReduceTransparencyNotifier, bool>(
  ReduceTransparencyNotifier.new,
);

class DefaultStylusOnlyNotifier extends Notifier<bool> {
  static const _key = 'kandly_default_stylus_only';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_key) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    state = value;
    await ref.read(sharedPreferencesProvider).setBool(_key, value);
  }
}

final defaultStylusOnlyProvider =
    NotifierProvider<DefaultStylusOnlyNotifier, bool>(
  DefaultStylusOnlyNotifier.new,
);
