import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:todo_app/extensions/context_extensions.dart';
import 'package:todo_app/extensions/font_size_extensions.dart';
import 'package:todo_app/extensions/spacing_extensions.dart';

/// ベースダイアログウィジェット。
class BaseDialog extends StatelessWidget {
  const BaseDialog({
    super.key,
    required this.content,
    required this.actions,
    this.title,
  });

  final String? title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: context.xLarge),
      child: Padding(
        padding: EdgeInsets.all(context.medium),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title ?? '',
                style: TextStyle(
                  fontSize: context.textTheme.medium,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Gap(context.xSmall),
            content,
            Gap(context.xLarge),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: actions,
            ),
          ],
        ),
      ),
    );
  }
}
