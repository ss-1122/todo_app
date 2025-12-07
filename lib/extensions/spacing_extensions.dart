import 'package:flutter/material.dart';

/// スペーシング（padding, margin, gap）のサイズ定義
extension SpacingExtensions on BuildContext {
  /// 極小スペース (4.0)
  double get xxSmall => 4.0;

  /// 小スペース (8.0)
  double get xSmall => 8.0;

  /// 中スペース (12.0)
  double get small => 12.0;

  /// 大スペース (16.0)
  double get medium => 16.0;

  /// 特大スペース (20.0)
  double get large => 20.0;

  /// 最大スペース (24.0)
  double get xLarge => 24.0;
}
