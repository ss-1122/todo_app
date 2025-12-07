import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:todo_app/extensions/context_extensions.dart';
import 'package:todo_app/extensions/font_size_extensions.dart';
import 'package:todo_app/extensions/spacing_extensions.dart';
import 'package:todo_app/model/todo.dart';
import 'package:todo_app/extensions/color_scheme_extensions.dart';
import 'package:todo_app/model/todo_list_state.dart';
import 'package:todo_app/use_case/todo_list_state_notifier.dart';
import 'package:todo_app/use_case/delete_mode_state.dart';
import 'package:todo_app/widget/base_dialog.dart';

/// Todoページ。
class TodoPage extends ConsumerWidget {
  const TodoPage({super.key});

  static const _delaySec = 2; // 自動リトライまでの時間

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.watch(todoListStateNotifierProvider);
    final isDeleteMode = ref.watch(deleteModeStateProvider);
    final selectedIndices = ref.watch(selectedIndicesProvider);

    // エラー時に自動リトライ
    ref.listen<AsyncValue<TodoListState>>(todoListStateNotifierProvider, (
      prev,
      next,
    ) {
      next.maybeWhen(
        error: (e, _) {
          Future.delayed(Duration(seconds: _delaySec), () {
            ref.invalidate(todoListStateNotifierProvider);
          });
        },
        orElse: () {},
      );
    });

    return Scaffold(
      appBar: AppBar(
        title: Text('TODO'),
        centerTitle: true,
        backgroundColor: context.colorScheme.headerBackgroundColor,
        elevation: 2,
        shadowColor: context.colorScheme.outline,
        // 削除ボタン
        leading: _TodoRemoveButton(),
        // 追加ボタン
        actions: [_TodoAddButton()],
        automaticallyImplyLeading: false,
      ),
      body: notifier.when(
        data: (data) {
          final todos = data.todos;
          return todos.isEmpty
              ? _EmptyBody()
              : Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.xxSmall,
                        ),
                        child: _TodoPageBody(todos: todos),
                      ),
                    ),
                    if (isDeleteMode && selectedIndices.isNotEmpty)
                      _DeleteSelectedButton(),
                  ],
                );
        },
        loading: () => Center(child: _PlatformActivityIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('ロードに失敗しました。自動で再試行中…'),
              Gap(context.large),
              _PlatformActivityIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}

/// プラットフォームに応じたローディングインジケーターウィジェット。
class _PlatformActivityIndicator extends StatelessWidget {
  const _PlatformActivityIndicator();

  @override
  Widget build(BuildContext context) {
    // OS間で大体同じような大きさになるように調整
    return Platform.isAndroid
        ? CircularProgressIndicator(strokeWidth: 2)
        : CupertinoActivityIndicator(radius: 18);
  }
}

/// Todoページのボディクラス。
class _TodoPageBody extends ConsumerWidget {
  const _TodoPageBody({required this.todos});

  final List<Todo> todos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDeleteMode = ref.watch(deleteModeStateProvider);
    final selectedIndices = ref.watch(selectedIndicesProvider);

    return CustomScrollView(
      slivers: [
        SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final todo = todos[index];
            final isSelected = selectedIndices.contains(index);
            return Column(
              children: [
                if (index == 0) Gap(context.xSmall),
                _Todo(
                  todo: todo,
                  index: index,
                  isDeleteMode: isDeleteMode,
                  isSelected: isSelected,
                ),
              ],
            );
          }, childCount: todos.length),
        ),
      ],
    );
  }
}

/// Todoが１件もない時のボディクラス。
class _EmptyBody extends StatelessWidget {
  const _EmptyBody();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colorScheme.emptyBackgroundColor,
      child: Center(
        child: Text(
          'Todoがありません',
          style: TextStyle(fontSize: context.textTheme.medium),
        ),
      ),
    );
  }
}

/// Todoウィジェット
class _Todo extends ConsumerWidget {
  const _Todo({
    required this.todo,
    required this.index,
    required this.isDeleteMode,
    required this.isSelected,
  });

  final Todo todo;
  final int index;
  final bool isDeleteMode;
  final bool isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final widget = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: Icon(
            todo.onCheck ? Icons.check_box : Icons.check_box_outline_blank,
            color: context.colorScheme.iconColor,
          ),
          onPressed: isDeleteMode
              ? null
              : () => ref
                    .read(todoListStateNotifierProvider.notifier)
                    .toggle(index),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: context.small),
            child: Text(
              todo.contents,
              style: TextStyle(
                fontSize: context.textTheme.small,
                decoration: todo.onCheck ? TextDecoration.lineThrough : null,
              ),
              maxLines: 1, // 1行だけ表示
              overflow: TextOverflow.ellipsis, // はみ出たら「...」で省略
            ),
          ),
        ),
      ],
    );

    if (!isDeleteMode) {
      return widget;
    }

    return GestureDetector(
      onTap: () {
        ref.read(selectedIndicesProvider.notifier).toggle(index);
      },
      child: Container(
        color: isSelected
            ? context.colorScheme.deleteSelectedBackgroundColor
            : Colors.transparent,
        child: widget,
      ),
    );
  }
}

/// 追加ボタン
class _TodoAddButton extends ConsumerWidget {
  const _TodoAddButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      icon: Icon(Icons.add, color: context.colorScheme.iconColor),
      onPressed: () async {
        // ユーザの入力を待ってTodoの内容を受け取る
        final contents = await showDialog<String?>(
          context: context,
          builder: (context) => _TodoEnterDialog(),
        );
        // ユーザがキャンセルボタンかダイアログ外をタップしてダイアログを閉じた時、
        // contentsはnullなので、非nullのときのみ更新する
        if (contents != null) {
          ref.read(todoListStateNotifierProvider.notifier).add(contents);
        }
      },
    );
  }
}

/// 削除ボタン
class _TodoRemoveButton extends ConsumerWidget {
  const _TodoRemoveButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDeleteMode = ref.watch(deleteModeStateProvider);

    return IconButton(
      icon: Icon(
        isDeleteMode ? Icons.close : Icons.delete,
        color: context.colorScheme.iconColor,
      ),
      onPressed: () async {
        if (isDeleteMode) {
          // 削除モードを終了
          ref.read(deleteModeStateProvider.notifier).disable();
          ref.read(selectedIndicesProvider.notifier).clear();
        } else {
          final notifier = await ref.read(todoListStateNotifierProvider.future);
          final todos = notifier.todos;
          if (todos.isEmpty) return;

          if (!context.mounted) return;
          final result = await showDialog<bool>(
            context: context,
            builder: (context) => _DeleteModeSelectionDialog(),
          );

          if (result == true) {
            // 選択削除モード
            ref.read(deleteModeStateProvider.notifier).enable();
            ref.read(selectedIndicesProvider.notifier).clear();
          } else if (result == false) {
            // 一括削除
            if (!context.mounted) return;
            await showDialog(
              context: context,
              builder: (context) => _TodoRemoveDialog(),
            );
          }
        }
      },
    );
  }
}

/// Todo入力ダイアログ
class _TodoEnterDialog extends StatefulWidget {
  const _TodoEnterDialog();

  @override
  State<_TodoEnterDialog> createState() => _TodoEnterDialogState();
}

class _TodoEnterDialogState extends State<_TodoEnterDialog> {
  late final TextEditingController _controller;
  bool _hasEnterError = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BaseDialog(
      title: '新規追加',
      content: Column(
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Todoを入力してね',
              hintStyle: TextStyle(fontSize: context.textTheme.small),
            ),
          ),
          if (_hasEnterError) _EnterErrorText(),
        ],
      ),
      actions: [
        Expanded(
          flex: 1,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.colorScheme.cancelButtonBackgroundColor,
              foregroundColor: context.colorScheme.cancelButtonForegroundColor,
              padding: EdgeInsets.symmetric(vertical: context.small),
            ),
            onPressed: () => context.pop(),
            child: Text(
              'キャンセル',
              style: TextStyle(fontSize: context.textTheme.small),
            ),
          ),
        ),
        Gap(context.xSmall),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.colorScheme.primary,
              foregroundColor: context.colorScheme.deleteButtonForegroundColor,
              padding: EdgeInsets.symmetric(vertical: context.small),
            ),
            onPressed: () {
              final text = _controller.text.trim();
              text.isEmpty
                  ? setState(() => _hasEnterError = true)
                  : context.pop(text);
            },
            child: Text(
              '追加',
              style: TextStyle(
                fontSize: context.textTheme.small,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Todo削除ダイアログ
class _TodoRemoveDialog extends ConsumerWidget {
  const _TodoRemoveDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BaseDialog(
      content: Text(
        'Todoリストを一括削除します。\nよろしいですか？',
        style: TextStyle(
          fontSize: context.textTheme.medium,
          color: context.colorScheme.warningTextColor,
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: Text(
            'やめておく',
            style: TextStyle(fontSize: context.textTheme.small),
          ),
          onPressed: () => context.pop(),
        ),
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: Text(
            '削除する',
            style: TextStyle(fontSize: context.textTheme.small),
          ),
          onPressed: () {
            ref.read(todoListStateNotifierProvider.notifier).clear();
            context.pop();
          },
        ),
      ],
    );
  }
}

/// 入力エラーテキストウィジェット。
class _EnterErrorText extends StatelessWidget {
  const _EnterErrorText();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(top: context.xxSmall),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          '※未入力のTodoは追加できません！',
          style: TextStyle(
            fontSize: context.textTheme.small,
            color: context.colorScheme.warningTextColor,
          ),
        ),
      ),
    );
  }
}

/// 削除モード選択ダイアログ（一括削除 or 選択削除）
class _DeleteModeSelectionDialog extends StatelessWidget {
  const _DeleteModeSelectionDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.colorScheme.dialogBackgroundColor,
      insetPadding: EdgeInsets.symmetric(horizontal: context.xLarge),
      child: Padding(
        padding: EdgeInsets.all(context.large),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '全削除するか、選択して削除するか選んでください。',
              style: TextStyle(fontSize: context.textTheme.small),
            ),
            Gap(context.large),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colorScheme.primary,
                foregroundColor:
                    context.colorScheme.deleteButtonForegroundColor,
                padding: EdgeInsets.symmetric(vertical: context.small),
              ),
              onPressed: () => context.pop(true),
              child: Text(
                '選択して削除',
                style: TextStyle(
                  fontSize: context.textTheme.small,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Gap(context.xSmall),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    context.colorScheme.deleteButtonBackgroundColor,
                foregroundColor:
                    context.colorScheme.deleteButtonForegroundColor,
                padding: EdgeInsets.symmetric(vertical: context.small),
              ),
              onPressed: () => context.pop(false),
              child: Text(
                '全削除',
                style: TextStyle(
                  fontSize: context.textTheme.small,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Gap(context.xSmall),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    context.colorScheme.cancelButtonBackgroundColor,
                foregroundColor:
                    context.colorScheme.cancelButtonForegroundColor,
                padding: EdgeInsets.symmetric(vertical: context.small),
              ),
              onPressed: () => context.pop(),
              child: Text(
                'キャンセル',
                style: TextStyle(fontSize: context.textTheme.small),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 選択したTodoを削除するボタン
class _DeleteSelectedButton extends ConsumerWidget {
  const _DeleteSelectedButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndices = ref.watch(selectedIndicesProvider);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.medium),
      decoration: BoxDecoration(
        color: context.colorScheme.dialogBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: context.colorScheme.shadowColor,
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: context.colorScheme.deleteButtonBackgroundColor,
          foregroundColor: context.colorScheme.deleteButtonForegroundColor,
          padding: EdgeInsets.symmetric(vertical: context.medium),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.xSmall),
          ),
        ),
        onPressed: () async {
          if (selectedIndices.isEmpty) return;

          // 確認ダイアログを表示
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) =>
                _ConfirmDeleteSelectedDialog(count: selectedIndices.length),
          );

          if (confirmed == true) {
            // インデックスを降順でソートして削除（後ろから削除することで、インデックスがずれない）
            final sortedIndices = selectedIndices.toList()
              ..sort((a, b) => b.compareTo(a));
            final notifier = ref.read(todoListStateNotifierProvider.notifier);

            for (final index in sortedIndices) {
              await notifier.remove(index);
            }

            // 削除モードを終了
            ref.read(deleteModeStateProvider.notifier).disable();
            ref.read(selectedIndicesProvider.notifier).clear();
          }
        },
        child: Text(
          '選択したTodoを削除する (${selectedIndices.length}件)',
          style: TextStyle(fontSize: context.textTheme.small),
        ),
      ),
    );
  }
}

/// 選択削除の確認ダイアログ
class _ConfirmDeleteSelectedDialog extends StatelessWidget {
  const _ConfirmDeleteSelectedDialog({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return BaseDialog(
      content: Text(
        '選択した$count件のTodoを削除します。\nよろしいですか？',
        style: TextStyle(
          fontSize: context.textTheme.medium,
          color: context.colorScheme.defaultTextColor,
        ),
      ),
      actions: [
        Expanded(
          flex: 1,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.colorScheme.cancelButtonBackgroundColor,
              foregroundColor: context.colorScheme.cancelButtonForegroundColor,
              padding: EdgeInsets.symmetric(vertical: context.small),
            ),
            onPressed: () => context.pop(false),
            child: Text(
              'キャンセル',
              style: TextStyle(fontSize: context.textTheme.small),
            ),
          ),
        ),
        Gap(context.xSmall),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.colorScheme.deleteButtonBackgroundColor,
              foregroundColor: context.colorScheme.deleteButtonForegroundColor,
              padding: EdgeInsets.symmetric(vertical: context.small),
            ),
            onPressed: () => context.pop(true),
            child: Text(
              '削除する',
              style: TextStyle(
                fontSize: context.textTheme.small,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
