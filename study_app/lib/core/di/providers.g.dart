// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sharedPreferences)
final sharedPreferencesProvider = SharedPreferencesProvider._();

final class SharedPreferencesProvider
    extends
        $FunctionalProvider<
          SharedPreferences,
          SharedPreferences,
          SharedPreferences
        >
    with $Provider<SharedPreferences> {
  SharedPreferencesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sharedPreferencesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sharedPreferencesHash();

  @$internal
  @override
  $ProviderElement<SharedPreferences> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SharedPreferences create(Ref ref) {
    return sharedPreferences(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SharedPreferences value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SharedPreferences>(value),
    );
  }
}

String _$sharedPreferencesHash() => r'1800bb9ae31283919a06797eb2880591fa58bc89';

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'59cce38d45eeaba199eddd097d8e149d66f9f3e1';

@ProviderFor(graphicCacheStore)
final graphicCacheStoreProvider = GraphicCacheStoreProvider._();

final class GraphicCacheStoreProvider
    extends
        $FunctionalProvider<
          GraphicCacheStore,
          GraphicCacheStore,
          GraphicCacheStore
        >
    with $Provider<GraphicCacheStore> {
  GraphicCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'graphicCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$graphicCacheStoreHash();

  @$internal
  @override
  $ProviderElement<GraphicCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GraphicCacheStore create(Ref ref) {
    return graphicCacheStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GraphicCacheStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GraphicCacheStore>(value),
    );
  }
}

String _$graphicCacheStoreHash() => r'09d07ef4a22ae6b9fb76d18eefe4ab7af979ddb8';

@ProviderFor(tokenStore)
final tokenStoreProvider = TokenStoreProvider._();

final class TokenStoreProvider
    extends $FunctionalProvider<TokenStore, TokenStore, TokenStore>
    with $Provider<TokenStore> {
  TokenStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tokenStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tokenStoreHash();

  @$internal
  @override
  $ProviderElement<TokenStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TokenStore create(Ref ref) {
    return tokenStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TokenStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TokenStore>(value),
    );
  }
}

String _$tokenStoreHash() => r'9aafdc23c5fb951930dd842c7bfa3f73f29b1cdc';

@ProviderFor(localNotificationService)
final localNotificationServiceProvider = LocalNotificationServiceProvider._();

final class LocalNotificationServiceProvider
    extends
        $FunctionalProvider<
          LocalNotificationService,
          LocalNotificationService,
          LocalNotificationService
        >
    with $Provider<LocalNotificationService> {
  LocalNotificationServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localNotificationServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localNotificationServiceHash();

  @$internal
  @override
  $ProviderElement<LocalNotificationService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LocalNotificationService create(Ref ref) {
    return localNotificationService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalNotificationService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalNotificationService>(value),
    );
  }
}

String _$localNotificationServiceHash() =>
    r'75d10e0179b3f7d36b86238bb229647ac1797977';

@ProviderFor(voiceRecorder)
final voiceRecorderProvider = VoiceRecorderProvider._();

final class VoiceRecorderProvider
    extends $FunctionalProvider<VoiceRecorder, VoiceRecorder, VoiceRecorder>
    with $Provider<VoiceRecorder> {
  VoiceRecorderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceRecorderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceRecorderHash();

  @$internal
  @override
  $ProviderElement<VoiceRecorder> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  VoiceRecorder create(Ref ref) {
    return voiceRecorder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoiceRecorder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoiceRecorder>(value),
    );
  }
}

String _$voiceRecorderHash() => r'be56686a2dfabf8d44086df1aaaa4dc8fd795264';

@ProviderFor(initialBackendConfig)
final initialBackendConfigProvider = InitialBackendConfigProvider._();

final class InitialBackendConfigProvider
    extends $FunctionalProvider<BackendConfig, BackendConfig, BackendConfig>
    with $Provider<BackendConfig> {
  InitialBackendConfigProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialBackendConfigProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialBackendConfigHash();

  @$internal
  @override
  $ProviderElement<BackendConfig> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackendConfig create(Ref ref) {
    return initialBackendConfig(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackendConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackendConfig>(value),
    );
  }
}

String _$initialBackendConfigHash() =>
    r'62bf81cb2d541951be4cd2b5a4d6d55fd24c4e9f';

@ProviderFor(BackendConfigState)
final backendConfigStateProvider = BackendConfigStateProvider._();

final class BackendConfigStateProvider
    extends $NotifierProvider<BackendConfigState, BackendConfig> {
  BackendConfigStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backendConfigStateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backendConfigStateHash();

  @$internal
  @override
  BackendConfigState create() => BackendConfigState();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackendConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackendConfig>(value),
    );
  }
}

String _$backendConfigStateHash() =>
    r'e4d659d0b2e47b2cf023a9406f3f8804c15931c5';

abstract class _$BackendConfigState extends $Notifier<BackendConfig> {
  BackendConfig build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<BackendConfig, BackendConfig>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BackendConfig, BackendConfig>,
              BackendConfig,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(backendRepository)
final backendRepositoryProvider = BackendRepositoryProvider._();

final class BackendRepositoryProvider
    extends
        $FunctionalProvider<
          BackendRepository,
          BackendRepository,
          BackendRepository
        >
    with $Provider<BackendRepository> {
  BackendRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backendRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backendRepositoryHash();

  @$internal
  @override
  $ProviderElement<BackendRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackendRepository create(Ref ref) {
    return backendRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackendRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackendRepository>(value),
    );
  }
}

String _$backendRepositoryHash() => r'0c7b829afea109fdadb8e95e1f68926111a11684';

@ProviderFor(notebookRepository)
final notebookRepositoryProvider = NotebookRepositoryProvider._();

final class NotebookRepositoryProvider
    extends
        $FunctionalProvider<
          NotebookRepository,
          NotebookRepository,
          NotebookRepository
        >
    with $Provider<NotebookRepository> {
  NotebookRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notebookRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notebookRepositoryHash();

  @$internal
  @override
  $ProviderElement<NotebookRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotebookRepository create(Ref ref) {
    return notebookRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotebookRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotebookRepository>(value),
    );
  }
}

String _$notebookRepositoryHash() =>
    r'38c20ee88f349b67d6ec6b58856dd0386d4a575a';

@ProviderFor(ThemeModeNotifier)
final themeModeProvider = ThemeModeNotifierProvider._();

final class ThemeModeNotifierProvider
    extends $NotifierProvider<ThemeModeNotifier, ThemeMode> {
  ThemeModeNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeModeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeModeNotifierHash();

  @$internal
  @override
  ThemeModeNotifier create() => ThemeModeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeMode>(value),
    );
  }
}

String _$themeModeNotifierHash() => r'2068a58f5f9d4d2c045c7ad060ee92409e705257';

abstract class _$ThemeModeNotifier extends $Notifier<ThemeMode> {
  ThemeMode build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ThemeMode, ThemeMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThemeMode, ThemeMode>,
              ThemeMode,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(homeMetrics)
final homeMetricsProvider = HomeMetricsProvider._();

final class HomeMetricsProvider
    extends
        $FunctionalProvider<
          AsyncValue<HomeMetrics>,
          HomeMetrics,
          FutureOr<HomeMetrics>
        >
    with $FutureModifier<HomeMetrics>, $FutureProvider<HomeMetrics> {
  HomeMetricsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeMetricsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeMetricsHash();

  @$internal
  @override
  $FutureProviderElement<HomeMetrics> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<HomeMetrics> create(Ref ref) {
    return homeMetrics(ref);
  }
}

String _$homeMetricsHash() => r'f52f47a35c93da182bb1992efcd171f9edb2c560';

@ProviderFor(libraryCards)
final libraryCardsProvider = LibraryCardsProvider._();

final class LibraryCardsProvider
    extends
        $FunctionalProvider<
          AsyncValue<FetchCardsResult>,
          FetchCardsResult,
          FutureOr<FetchCardsResult>
        >
    with $FutureModifier<FetchCardsResult>, $FutureProvider<FetchCardsResult> {
  LibraryCardsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryCardsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryCardsHash();

  @$internal
  @override
  $FutureProviderElement<FetchCardsResult> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FetchCardsResult> create(Ref ref) {
    return libraryCards(ref);
  }
}

String _$libraryCardsHash() => r'fdc063822f0b532d9406cd673377ad32a0e9882b';

@ProviderFor(dueCardsPreview)
final dueCardsPreviewProvider = DueCardsPreviewProvider._();

final class DueCardsPreviewProvider
    extends
        $FunctionalProvider<
          AsyncValue<FetchCardsResult>,
          FetchCardsResult,
          FutureOr<FetchCardsResult>
        >
    with $FutureModifier<FetchCardsResult>, $FutureProvider<FetchCardsResult> {
  DueCardsPreviewProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dueCardsPreviewProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dueCardsPreviewHash();

  @$internal
  @override
  $FutureProviderElement<FetchCardsResult> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FetchCardsResult> create(Ref ref) {
    return dueCardsPreview(ref);
  }
}

String _$dueCardsPreviewHash() => r'56f931a96523ba68b8be3a3cae102a364f001569';
