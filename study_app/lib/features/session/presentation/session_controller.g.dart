// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(SessionController)
final sessionControllerProvider = SessionControllerProvider._();

final class SessionControllerProvider
    extends $NotifierProvider<SessionController, StudySessionState> {
  SessionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionControllerHash();

  @$internal
  @override
  SessionController create() => SessionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StudySessionState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StudySessionState>(value),
    );
  }
}

String _$sessionControllerHash() => r'ecb080df0d61cd80ca299c7ea3bc6ce0c5f8c16b';

abstract class _$SessionController extends $Notifier<StudySessionState> {
  StudySessionState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<StudySessionState, StudySessionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<StudySessionState, StudySessionState>,
              StudySessionState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
