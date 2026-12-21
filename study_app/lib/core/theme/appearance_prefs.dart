import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/notebooks/domain/notebook_models.dart';
import '../di/providers.dart';
import 'kandly_theme.dart';

/// User-defined custom tag replacing hardcoded STEM subject labels.
@immutable
class UserTag {
  const UserTag({
    required this.id,
    required this.name,
    required this.colorHex,
  });

  final String id;
  final String name;
  final String colorHex;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color_hex': colorHex,
      };

  factory UserTag.fromJson(Map<String, dynamic> json) => UserTag(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        colorHex: json['color_hex']?.toString() ?? '#E65C00',
      );
}

const List<String> kCozyTagPalette = <String>[
  '#E07A5F', // Terracota suave
  '#E69F66', // Durazno cálido
  '#6B9E78', // Salvia dulce
  '#5B8FB9', // Azul cielo
  '#8E7DBE', // Lavanda suave
  '#D4739A', // Rosa pétalo
  '#C99E48', // Miel
  '#5E8B96', // Verde mar
];

class UserTagsNotifier extends Notifier<List<UserTag>> {
  static const _key = 'kandly_user_tags_v1';

  @override
  List<UserTag> build() {
    try {
      final prefs = ref.watch(sharedPreferencesProvider);
      final raw = prefs.getString(_key);
      if (raw == null || raw.trim().isEmpty) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(UserTag.fromJson)
          .where((t) => t.name.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _save(List<UserTag> next) async {
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode(next.map((t) => t.toJson()).toList()));
  }

  Future<UserTag> addTag({
    required String name,
    required String colorHex,
  }) async {
    final cleanName = name.trim();
    final existing = state.where(
      (t) => t.name.toLowerCase() == cleanName.toLowerCase(),
    );
    if (existing.isNotEmpty) return existing.first;
    final tag = UserTag(
      id: 'tag_${DateTime.now().microsecondsSinceEpoch}',
      name: cleanName,
      colorHex: colorHex,
    );
    await _save([...state, tag]);
    return tag;
  }

  Future<void> renameTag(String id, String name, String colorHex) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    await _save([
      for (final t in state)
        if (t.id == id)
          UserTag(id: t.id, name: clean, colorHex: colorHex)
        else
          t,
    ]);
  }

  Future<void> deleteTag(String id) async {
    await _save(state.where((t) => t.id != id).toList());
  }
}

final userTagsProvider = NotifierProvider<UserTagsNotifier, List<UserTag>>(
  UserTagsNotifier.new,
);

/// Configurable Hold-to-Snap delay for Pen Advanced Configuration.
enum HoldToSnapDuration {
  disabled('disabled', 'Desactivar', 0),
  short('short', 'Corto', 350),
  defaultDuration('default', 'Predeterminado', 650),
  long('long', 'Largo', 1000);

  const HoldToSnapDuration(this.wire, this.label, this.milliseconds);
  final String wire;
  final String label;
  final int milliseconds;

  bool get isEnabled => milliseconds > 0;

  static HoldToSnapDuration fromWire(String? raw) {
    for (final v in HoldToSnapDuration.values) {
      if (v.wire == raw) return v;
    }
    return HoldToSnapDuration.defaultDuration;
  }
}

/// Real-time stroke smoothing / stabilizer strength for Pen Advanced Configuration.
enum StrokeStabilizerLevel {
  basic('basic', 'Básico', 0.0),
  smooth('smooth', 'Suave', 0.35),
  silky('silky', 'Sedoso', 0.58),
  high('high', 'Alto', 0.76);

  const StrokeStabilizerLevel(this.wire, this.label, this.smoothingAlpha);
  final String wire;
  final String label;
  /// EMA interpolation weight (0 = raw points, higher = smoother).
  final double smoothingAlpha;

  static StrokeStabilizerLevel fromWire(String? raw) {
    for (final v in StrokeStabilizerLevel.values) {
      if (v.wire == raw) return v;
    }
    return StrokeStabilizerLevel.basic;
  }
}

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
  static const _lastLightKey = 'kandly_last_light_theme_v1';
  static const _lastDarkKey = 'kandly_last_dark_theme_v1';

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

  KandlyThemeId get lastLightTheme {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs.getString(_lastLightKey);
    if (raw != null && raw.isNotEmpty) {
      final parsed = KandlyThemeId.fromWire(raw);
      if (!parsed.isDark) return parsed;
    }
    return state.isDark ? state.pairedCounterpart : state;
  }

  KandlyThemeId get lastDarkTheme {
    final prefs = ref.read(sharedPreferencesProvider);
    final raw = prefs.getString(_lastDarkKey);
    if (raw != null && raw.isNotEmpty) {
      final parsed = KandlyThemeId.fromWire(raw);
      if (parsed.isDark) return parsed;
    }
    return state.isDark ? state : state.pairedCounterpart;
  }

  /// Target theme that [toggleLightDark] will transition to next.
  KandlyThemeId get nextToggleTarget {
    if (state.isDark) {
      final rememberedLight = lastLightTheme;
      // Prefer the paired light counterpart if the current dark theme matches it,
      // otherwise restore the last explicitly chosen light theme.
      if (rememberedLight.pairedCounterpart == state) {
        return rememberedLight;
      }
      return state.pairedCounterpart;
    }
    return state.pairedCounterpart;
  }

  Future<void> setTheme(KandlyThemeId next) async {
    state = next;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_key, next.wire);
    if (next.isDark) {
      await prefs.setString(_lastDarkKey, next.wire);
    } else {
      await prefs.setString(_lastLightKey, next.wire);
    }
  }

  /// Smart Light ↔ Dark toggle that preserves the user's chosen theme family
  /// (e.g., Azul Estudio ↔ Noche Nórdica, Bosque Salvia ↔ Bosque Nocturno,
  /// Sepia Académico ↔ Sepia Nocturno, Papel Claro ↔ Tinta Oscura).
  Future<KandlyThemeId> toggleLightDark() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final current = state;
    late final KandlyThemeId target;
    if (current.isDark) {
      // Going dark -> light: return to paired light theme (or remembered light theme)
      final savedLightRaw = prefs.getString(_lastLightKey);
      if (savedLightRaw != null && savedLightRaw.isNotEmpty) {
        final savedLight = KandlyThemeId.fromWire(savedLightRaw);
        target = (!savedLight.isDark && savedLight.pairedCounterpart == current)
            ? savedLight
            : current.pairedCounterpart;
      } else {
        target = current.pairedCounterpart;
      }
    } else {
      // Going light -> dark: remember current light theme and switch to its natural dark pair
      await prefs.setString(_lastLightKey, current.wire);
      target = current.pairedCounterpart;
    }
    await setTheme(target);
    return target;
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
    // Keep Hold-to-Snap duration setting synchronized
    final curDur = ref.read(holdToSnapDurationProvider);
    if (!value && curDur.isEnabled) {
      await ref
          .read(holdToSnapDurationProvider.notifier)
          .setDuration(HoldToSnapDuration.disabled, syncAutoShape: false);
    } else if (value && !curDur.isEnabled) {
      await ref
          .read(holdToSnapDurationProvider.notifier)
          .setDuration(
            HoldToSnapDuration.defaultDuration,
            syncAutoShape: false,
          );
    }
  }
}

final autoShapeEnabledProvider =
    NotifierProvider<AutoShapeEnabledNotifier, bool>(
  AutoShapeEnabledNotifier.new,
);

class HoldToSnapDurationNotifier extends Notifier<HoldToSnapDuration> {
  static const _key = 'kandly_hold_to_snap_duration_v1';

  @override
  HoldToSnapDuration build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      return HoldToSnapDuration.fromWire(raw);
    }
    final enabled = prefs.getBool('kandly_auto_shape_enabled') ?? true;
    return enabled
        ? HoldToSnapDuration.defaultDuration
        : HoldToSnapDuration.disabled;
  }

  Future<void> setDuration(
    HoldToSnapDuration next, {
    bool syncAutoShape = true,
  }) async {
    state = next;
    await ref.read(sharedPreferencesProvider).setString(_key, next.wire);
    if (syncAutoShape) {
      await ref
          .read(autoShapeEnabledProvider.notifier)
          .setEnabled(next.isEnabled);
    }
  }
}

final holdToSnapDurationProvider =
    NotifierProvider<HoldToSnapDurationNotifier, HoldToSnapDuration>(
  HoldToSnapDurationNotifier.new,
);

class StrokeStabilizerNotifier extends Notifier<StrokeStabilizerLevel> {
  static const _key = 'kandly_stroke_stabilizer_v1';

  @override
  StrokeStabilizerLevel build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return StrokeStabilizerLevel.fromWire(prefs.getString(_key));
  }

  Future<void> setLevel(StrokeStabilizerLevel next) async {
    state = next;
    await ref.read(sharedPreferencesProvider).setString(_key, next.wire);
  }
}

final strokeStabilizerProvider =
    NotifierProvider<StrokeStabilizerNotifier, StrokeStabilizerLevel>(
  StrokeStabilizerNotifier.new,
);

class SharedFavoriteToolsNotifier extends Notifier<bool> {
  static const _key = 'kandly_shared_favorite_tools_v1';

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

final sharedFavoriteToolsProvider =
    NotifierProvider<SharedFavoriteToolsNotifier, bool>(
  SharedFavoriteToolsNotifier.new,
);

class WritingSoundEnabledNotifier extends Notifier<bool> {
  static const _key = 'kandly_writing_sound_enabled_v1';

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

final writingSoundEnabledProvider =
    NotifierProvider<WritingSoundEnabledNotifier, bool>(
  WritingSoundEnabledNotifier.new,
);

enum PaperSoundTexture {
  smooth('smooth', 'Liso'),
  cotton('cotton', 'Algodón'),
  notebook('notebook', 'Cuaderno');

  const PaperSoundTexture(this.wire, this.label);
  final String wire;
  final String label;

  static PaperSoundTexture fromWire(String? raw) {
    for (final t in PaperSoundTexture.values) {
      if (t.wire == raw) return t;
    }
    return PaperSoundTexture.cotton;
  }
}

class WritingSoundVolumeNotifier extends Notifier<double> {
  static const _key = 'kandly_writing_sound_volume_v1';

  @override
  double build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return (prefs.getDouble(_key) ?? 0.75).clamp(0.1, 1.0);
  }

  Future<void> setVolume(double value) async {
    final clamped = value.clamp(0.1, 1.0);
    state = clamped;
    await ref.read(sharedPreferencesProvider).setDouble(_key, clamped);
  }
}

final writingSoundVolumeProvider =
    NotifierProvider<WritingSoundVolumeNotifier, double>(
  WritingSoundVolumeNotifier.new,
);

class WritingSoundTextureNotifier extends Notifier<PaperSoundTexture> {
  static const _key = 'kandly_writing_sound_texture_v1';

  @override
  PaperSoundTexture build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return PaperSoundTexture.fromWire(prefs.getString(_key));
  }

  Future<void> setTexture(PaperSoundTexture texture) async {
    state = texture;
    await ref.read(sharedPreferencesProvider).setString(_key, texture.wire);
  }
}

final writingSoundTextureProvider =
    NotifierProvider<WritingSoundTextureNotifier, PaperSoundTexture>(
  WritingSoundTextureNotifier.new,
);

class FavoriteInkColorsNotifier extends Notifier<List<Color>> {
  static const _key = 'kandly_favorite_ink_colors_v1';
  static const defaultColors = <Color>[
    Color(0xFF1A1816),
    Color(0xFF1B365D),
    Color(0xFFE65C00),
    Color(0xFF1F6B48),
    Color(0xFF2563EB),
    Color(0xFFBE123C),
    Color(0xFFF2C94C),
  ];

  @override
  List<Color> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getStringList(_key);
    if (raw == null || raw.isEmpty) return List<Color>.from(defaultColors);
    final parsed = <Color>[];
    for (final hex in raw) {
      final v = int.tryParse(hex);
      if (v != null) parsed.add(Color(v));
    }
    return parsed.isNotEmpty ? parsed : List<Color>.from(defaultColors);
  }

  Future<void> addFavorite(Color color) async {
    final argb = color.toARGB32();
    final next = [
      color,
      ...state.where((c) => c.toARGB32() != argb),
    ].take(8).toList();
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_key, next.map((c) => c.toARGB32().toString()).toList());
  }
}

final favoriteInkColorsProvider =
    NotifierProvider<FavoriteInkColorsNotifier, List<Color>>(
  FavoriteInkColorsNotifier.new,
);

class EditorialDocModeNotifier extends Notifier<EditorialDocumentMode> {
  static const _key = 'kandly_editorial_doc_mode_v1';

  @override
  EditorialDocumentMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return EditorialDocumentMode.fromWire(prefs.getString(_key));
  }

  Future<void> setMode(EditorialDocumentMode mode) async {
    state = mode;
    await ref.read(sharedPreferencesProvider).setString(_key, mode.wire);
  }
}

final editorialDocModeProvider =
    NotifierProvider<EditorialDocModeNotifier, EditorialDocumentMode>(
  EditorialDocModeNotifier.new,
);

class AppleVisionAutoOcrNotifier extends Notifier<bool> {
  static const _key = 'kandly_apple_vision_auto_ocr_v1';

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

final appleVisionAutoOcrProvider =
    NotifierProvider<AppleVisionAutoOcrNotifier, bool>(
  AppleVisionAutoOcrNotifier.new,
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

/// Global offline no-AI mode toggle: runs document conversion, OCR, geometric diagrams,
/// and study flows strictly on-device without calling Gemini or Mac AI endpoints.
class LocalOnlyNoAiNotifier extends Notifier<bool> {
  static const kPrefKey = 'kandly_local_only_no_ai_v1';

  @override
  bool build() {
    try {
      final prefs = ref.watch(sharedPreferencesProvider);
      return prefs.getBool(kPrefKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setEnabled(bool value) async {
    state = value;
    try {
      await ref.read(sharedPreferencesProvider).setBool(kPrefKey, value);
    } catch (_) {}
  }
}

final localOnlyNoAiProvider = NotifierProvider<LocalOnlyNoAiNotifier, bool>(
  LocalOnlyNoAiNotifier.new,
);
