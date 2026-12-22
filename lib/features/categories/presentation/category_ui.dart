import 'package:flutter/material.dart';
import 'package:snapseek/features/categories/domain/screenshot_category.dart';

/// UI metadata (Material icons) for [ScreenshotCategory].
extension ScreenshotCategoryUi on ScreenshotCategory {
  IconData get icon {
    switch (this) {
      case ScreenshotCategory.codesAndPasswords:
        return Icons.key_outlined;
      case ScreenshotCategory.receipts:
        return Icons.receipt_long_outlined;
      case ScreenshotCategory.recipes:
        return Icons.restaurant_menu_outlined;
      case ScreenshotCategory.addresses:
        return Icons.location_on_outlined;
      case ScreenshotCategory.products:
        return Icons.shopping_bag_outlined;
      case ScreenshotCategory.notes:
        return Icons.sticky_note_2_outlined;
      case ScreenshotCategory.other:
        return Icons.category_outlined;
    }
  }

  /// Compact label for small thumbnail overlay badges on a 3-column grid.
  String get shortLabel {
    switch (this) {
      case ScreenshotCategory.codesAndPasswords:
        return 'Codes';
      case ScreenshotCategory.receipts:
        return 'Receipts';
      case ScreenshotCategory.recipes:
        return 'Recipes';
      case ScreenshotCategory.addresses:
        return 'Addresses';
      case ScreenshotCategory.products:
        return 'Products';
      case ScreenshotCategory.notes:
        return 'Notes';
      case ScreenshotCategory.other:
        return 'Other';
    }
  }
}
