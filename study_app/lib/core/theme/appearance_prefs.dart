import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/providers.dart';
import 'kandly_theme.dart';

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

class KandlyThemeIdNotifier extends Notifier<KandlyThemeId> {
  static const _key = 'kandly_theme_id_v2';

  @override
  KandlyThemeId build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs.getString(_key);
    if (saved != null && saved.isNotEmpty) {
      return KandlyThemeId.fromWire(saved);
    }
    final legacyMode = prefs.getString('kandly_theme_mode');
    return legacyMode == 'dark'
        ? KandlyThemeId.inkDark
        : KandlyThemeId.paperLight;
  }

  Future<void> setTheme(KandlyThemeId next) async {
    state = next;
    await ref.read(sharedPreferencesProvider).setString(_key, next.wire);
  }
}

final kandlyThemeIdProvider =
    NotifierProvider<KandlyThemeIdNotifier, KandlyThemeId>(
  KandlyThemeIdNotifier.new,
);

class SyncGraphicsWithUiThemeNotifier extends Notifier<bool> {
  static const _key = 'kandly_sync_graphics_theme';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_key) ?? true;
  }

  Future<void> setSynced(bool value) async {
    state = value;
    await ref.read(sharedPreferencesProvider).setBool(_key, value);
  }
}

final syncGraphicsWithUiThemeProvider =
    NotifierProvider<SyncGraphicsWithUiThemeNotifier, bool>(
  SyncGraphicsWithUiThemeNotifier.new,
);

class GraphicsThemeIdNotifier extends Notifier<KandlyThemeId> {
  static const _key = 'kandly_graphics_theme_id';

  @override
  KandlyThemeId build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return KandlyThemeId.fromWire(prefs.getString(_key));
  }

  Future<void> setTheme(KandlyThemeId next) async {
    state = next;
    await ref.read(sharedPreferencesProvider).setString(_key, next.wire);
  }
}

final graphicsThemeIdProvider =
    NotifierProvider<GraphicsThemeIdNotifier, KandlyThemeId>(
  GraphicsThemeIdNotifier.new,
);

final effectiveGraphicsThemeIdProvider = Provider<KandlyThemeId>((ref) {
  final synced = ref.watch(syncGraphicsWithUiThemeProvider);
  if (synced) {
    return ref.watch(kandlyThemeIdProvider);
  }
  return ref.watch(graphicsThemeIdProvider);
});

class AutoShapeEnabledNotifier extends Notifier<bool> {
  static const _key = 'kandly_auto_shape_enabled';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_key) ?? true;
  }

  Future<void> setEnabled(bool value) async {
    state = value;
    await ref.read(sharedPreferencesProvider).setBool(_key, value);
  }
}

final autoShapeEnabledProvider =
    NotifierProvider<AutoShapeEnabledNotifier, bool>(
  AutoShapeEnabledNotifier.new,
);

class OnboardingCompletedNotifier extends Notifier<bool> {
  static const _key = 'kandly_onboarding_completed_v2';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_key) ?? false;
  }

  Future<void> setCompleted(bool value) async {
    state = value;
    await ref.read(sharedPreferencesProvider).setBool(_key, value);
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
  OnboardingCompletedNotifier.new,
);
