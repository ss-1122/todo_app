// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delete_mode_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$deleteModeStateHash() => r'cdc7e8aeb7eb24a3292694563c89e9da83a0dca2';

/// 削除モードの状態を管理するプロバイダー
///
/// Copied from [DeleteModeState].
@ProviderFor(DeleteModeState)
final deleteModeStateProvider =
    AutoDisposeNotifierProvider<DeleteModeState, bool>.internal(
      DeleteModeState.new,
      name: r'deleteModeStateProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$deleteModeStateHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$DeleteModeState = AutoDisposeNotifier<bool>;
String _$selectedIndicesHash() => r'8ac2359d8cc994b8bdb103fbc9d8cbf16f4eebd4';

/// 選択された削除対象のインデックスを管理するプロバイダー
///
/// Copied from [SelectedIndices].
@ProviderFor(SelectedIndices)
final selectedIndicesProvider =
    AutoDisposeNotifierProvider<SelectedIndices, Set<int>>.internal(
      SelectedIndices.new,
      name: r'selectedIndicesProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$selectedIndicesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$SelectedIndices = AutoDisposeNotifier<Set<int>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
