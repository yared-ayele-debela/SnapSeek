/// Auto-detected (or manually overridden) screenshot categories.
enum ScreenshotCategory {
  codesAndPasswords(
    dbValue: 'codes_and_passwords',
    displayName: 'Codes & Passwords',
  ),
  receipts(
    dbValue: 'receipts',
    displayName: 'Receipts',
  ),
  recipes(
    dbValue: 'recipes',
    displayName: 'Recipes',
  ),
  addresses(
    dbValue: 'addresses',
    displayName: 'Addresses',
  ),
  products(
    dbValue: 'products',
    displayName: 'Products',
  ),
  notes(
    dbValue: 'notes',
    displayName: 'Notes',
  ),
  other(
    dbValue: 'other',
    displayName: 'Other',
  );

  const ScreenshotCategory({
    required this.dbValue,
    required this.displayName,
  });

  /// Canonical value persisted in SQLite `screenshots.category`.
  final String dbValue;

  /// Human-readable label shown in the UI.
  final String displayName;

  /// Parses a stored database value into a [ScreenshotCategory], defaulting to
  /// [ScreenshotCategory.other].
  static ScreenshotCategory fromDbValue(String value) {
    final normalized = value.trim().toLowerCase();
    for (final category in ScreenshotCategory.values) {
      if (category.dbValue == normalized ||
          category.displayName.toLowerCase() == normalized) {
        return category;
      }
    }
    return ScreenshotCategory.other;
  }
}
