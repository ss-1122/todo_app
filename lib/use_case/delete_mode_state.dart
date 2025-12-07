import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'delete_mode_state.g.dart';

/// 削除モードの状態を管理するプロバイダー
@riverpod
class DeleteModeState extends _$DeleteModeState {
  @override
  bool build() => false;

  /// 削除モードを有効にする
  void enable() => state = true;

  /// 削除モードを無効にする
  void disable() => state = false;

  /// 削除モードをトグルする
  void toggle() => state = !state;
}

/// 選択された削除対象のインデックスを管理するプロバイダー
@riverpod
class SelectedIndices extends _$SelectedIndices {
  @override
  Set<int> build() => {};

  /// インデックスを追加する
  void add(int index) {
    state = {...state, index};
  }

  /// インデックスを削除する
  void remove(int index) {
    state = {...state}..remove(index);
  }

  /// インデックスをトグルする
  void toggle(int index) {
    if (state.contains(index)) {
      remove(index);
    } else {
      add(index);
    }
  }

  /// すべてクリアする
  void clear() {
    state = {};
  }
}
