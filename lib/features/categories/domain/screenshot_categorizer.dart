import 'package:snapseek/features/categories/domain/screenshot_category.dart';

/// Pure Dart rule-based screenshot classifier combining English & Italian
/// text patterns with on-device ML Kit image labels.
abstract final class ScreenshotCategorizer {
  /// Maximum character distance between a 4–8 digit number and a code keyword
  /// for the number to be considered a verification/access code.
  static const int codeKeywordProximityChars = 60;

  // --- Codes & Passwords ---

  /// Phrases that should NOT trigger the Italian "codice" code heuristic
  /// (common on receipts, invoices, and addresses).
  static final RegExp _nonSecretCodePhrases = RegExp(
    r'\b(codice\s+fiscale|codice\s+postale|codice\s+avviamento|codice\s+cliente|codice\s+articolo|codice\s+prodotto|codice\s+barre|codice\s+a\s+barre|zip\s+code|postal\s+code|area\s+code|bar\s*code)\b',
    caseSensitive: false,
  );

  static final RegExp _explicitSecretPhrase = RegExp(
    r'\b(wi-?fi\s+password|password\s+di\s+rete|recovery\s+codes?|codic[ei]\s+di\s+recupero|backup\s+codes?|codic[ei]\s+di\s+backup|one[- ]time\s+(password|code)|2fa|two[- ]factor|autenticazione\s+a\s+due\s+fattori|authenticator|verification\s+code|codice\s+di\s+verifica|security\s+code|codice\s+di\s+sicurezza|codice\s+otp|passcode)\b',
    caseSensitive: false,
  );

  static final RegExp _credentialAssignment = RegExp(
    r'\b(password|passwd|pwd|passcode|chiave\s+di\s+rete)\s*[:=]\s*\S{4,}',
    caseSensitive: false,
  );

  static final RegExp _candidateCodeNumber = RegExp(
    r'(?<!\d)(\d{4,8}|\d{3}\s\d{3})(?!\d)',
  );

  static final RegExp _codeNearbyKeyword = RegExp(
    r'\b(code|codice|otp|pin|passcode|password|verify|verification|verifica|security|sicurezza|token|login|accesso|conferma|confirmation|2fa|auth|sblocco|unlock|voucher|coupon|promo|secret|chiave)\b',
    caseSensitive: false,
  );

  // --- Receipts ---

  static final RegExp _strongReceiptKeyword = RegExp(
    r'\b(receipt|scontrino|ricevuta|fattura|invoice|documento\s+commerciale|partita\s+iva|p\.?\s*iva|registratore\s+telematico|corrispettivo)\b',
    caseSensitive: false,
  );

  static final RegExp _receiptTotalKeyword = RegExp(
    r'\b(total|totale|subtotal|subtotale|grand\s+total|order\s+total|importo|pagato|bancomat|contanti|resto|iva|vat|tax)\b',
    caseSensitive: false,
  );

  static final RegExp _currencyOrPrice = RegExp(
    r'(?:€|\$|£|\beur\b|\busd\b|\bgbp\b)\s*\d|\d+[.,]\d{2}\s*(?:€|\$|£|\beur\b|\busd\b|\bgbp\b)|\b\d+[.,]\d{2}\b',
    caseSensitive: false,
  );

  static const Set<String> _receiptLabels = {'receipt', 'invoice'};

  // --- Recipes ---

  static final RegExp _strongRecipeKeyword = RegExp(
    r'\b(ingredients|ingredienti|recipe|ricetta|preparazione|procedimento|servings|porzioni|dosi\s+per|prep\s+time|cook\s+time|tempo\s+di\s+preparazione|preheat|preriscalda|cottura)\b',
    caseSensitive: false,
  );

  static final RegExp _cookingUnitPattern = RegExp(
    r'\b\d+\s*(g|gr|kg|ml|cl|oz|cup|cups|tbsp|tsp|tablespoons?|teaspoons?|cucchiai[no]?)\b|\bq\.?\s*b\.?\b|\b\d{2,3}\s*°\s*[cf]\b',
    caseSensitive: false,
  );

  static final RegExp _cookingContextKeyword = RegExp(
    r'\b(oven|forno|bake|boil|cook|simmer|cuocere|mescolare|impasto|farina|flour|sugar|zucchero|salt|sale|olive\s+oil|olio|butter|burro|garlic|aglio|pasta|minutes|minuti)\b',
    caseSensitive: false,
  );

  static const Set<String> _foodLabels = {
    'food',
    'dish',
    'cuisine',
    'recipe',
    'baked goods',
    'pasta',
    'pizza',
    'dessert',
    'salad',
    'soup',
    'ingredient',
    'meal',
    'cooking',
  };

  // --- Addresses ---

  static final RegExp _italianStreetPattern = RegExp(
    r'\b(via|viale|piazza|piazzale|corso|largo|vicolo|strada|lungotevere|contrada)\s+[a-zà-ü][a-zà-ü\x27\-\s]{2,}',
    caseSensitive: false,
  );

  static final RegExp _englishStreetPattern = RegExp(
    r'\b\d{1,5}\s+[a-z0-9.\x27\-\s]{2,35}\b(street|st\.?|avenue|ave\.?|road|rd\.?|boulevard|blvd\.?|lane|ln\.?|drive|dr\.?|square|sq\.?|place|pl\.?|court|ct\.?|terrace)\b',
    caseSensitive: false,
  );

  static final RegExp _addressContextKeyword = RegExp(
    r'\b(address|indirizzo|directions|indicazioni|zip\s+code|postal\s+code|open\s+now|aperto\s+ora|min\s+(walk|drive)|km\s+away|google\s+maps)\b',
    caseSensitive: false,
  );

  static const Set<String> _mapLabels = {'map'};

  // --- Products ---

  static final RegExp _strongShoppingKeyword = RegExp(
    r'\b(add\s+to\s+cart|add\s+to\s+bag|buy\s+now|aggiungi\s+al\s+carrello|acquista\s+ora|free\s+shipping|spedizione\s+gratuita|in\s+stock|out\s+of\s+stock|wishlist|lista\s+desideri|recensioni|customer\s+reviews)\b',
    caseSensitive: false,
  );

  static final RegExp _shoppingContextKeyword = RegExp(
    r'\b(price|prezzo|size|taglia|color|colore|delivery|consegna|discount|sconto|disponibile|disponibilit[aà]|acquista|reviews|brand|amazon|zalando|ebay|ikea)\b',
    caseSensitive: false,
  );

  static const Set<String> _productLabels = {
    'shoe',
    'footwear',
    'sneaker',
    'clothing',
    'bag',
    'handbag',
    'backpack',
    'watch',
    'furniture',
    'chair',
    'table',
    'laptop',
    'headphones',
    'electronics',
    'product',
    'cosmetics',
    'perfume',
    'eyewear',
    'glasses',
    'sunglasses',
    'bicycle',
    'jacket',
    'dress',
    'shirt',
    'outerwear',
  };

  // --- Notes ---

  static final RegExp _noteCueKeyword = RegExp(
    r'\b(to-?do|checklist|reminder|promemoria|appunti|notes?|lista)\b',
    caseSensitive: false,
  );

  static final RegExp _bulletLinePattern = RegExp(
    r'^\s*([-•*]|\d+[.)])\s+\S+',
    multiLine: true,
  );

  /// Classifies a screenshot using its extracted [ocrText] and optional
  /// on-device image [labels].
  static ScreenshotCategory classify({
    required String ocrText,
    Iterable<String> labels = const [],
  }) {
    final text = ocrText.trim();
    final normalizedLabels = labels
        .map((l) => l.trim().toLowerCase())
        .where((l) => l.isNotEmpty)
        .toSet();

    if (_isCodesAndPasswords(text)) {
      return ScreenshotCategory.codesAndPasswords;
    }

    if (_isReceipt(text, normalizedLabels)) {
      return ScreenshotCategory.receipts;
    }

    if (_isRecipe(text, normalizedLabels)) {
      return ScreenshotCategory.recipes;
    }

    if (_isAddress(text, normalizedLabels)) {
      return ScreenshotCategory.addresses;
    }

    if (_isProduct(text, normalizedLabels)) {
      return ScreenshotCategory.products;
    }

    if (_isNote(text)) {
      return ScreenshotCategory.notes;
    }

    return ScreenshotCategory.other;
  }

  static bool _isCodesAndPasswords(String text) {
    if (text.isEmpty) {
      return false;
    }

    // Remove false-positive "codice ..." phrases such as "codice fiscale"
    // or "postal code" before testing for secret/OTP codes.
    final sanitized = text.replaceAll(_nonSecretCodePhrases, ' ');

    if (_explicitSecretPhrase.hasMatch(sanitized) ||
        _credentialAssignment.hasMatch(sanitized)) {
      return true;
    }

    // A bare 4–8 digit number ONLY counts as a code if a related keyword is
    // nearby (within [codeKeywordProximityChars] characters).
    for (final match in _candidateCodeNumber.allMatches(sanitized)) {
      final windowStart = (match.start - codeKeywordProximityChars).clamp(
        0,
        sanitized.length,
      );
      final windowEnd = (match.end + codeKeywordProximityChars).clamp(
        0,
        sanitized.length,
      );
      final window = sanitized.substring(windowStart, windowEnd);
      if (_codeNearbyKeyword.hasMatch(window)) {
        return true;
      }
    }

    return false;
  }

  static bool _isReceipt(String text, Set<String> labels) {
    if (labels.any(_receiptLabels.contains)) {
      return true;
    }
    if (text.isEmpty) {
      return false;
    }
    if (_strongReceiptKeyword.hasMatch(text)) {
      return true;
    }
    return _receiptTotalKeyword.hasMatch(text) &&
        _currencyOrPrice.hasMatch(text);
  }

  static bool _isRecipe(String text, Set<String> labels) {
    if (text.isNotEmpty) {
      if (_strongRecipeKeyword.hasMatch(text)) {
        return true;
      }
      if (_cookingUnitPattern.hasMatch(text) &&
          _cookingContextKeyword.hasMatch(text)) {
        return true;
      }
    }

    final foodLabelMatches = labels.where(_foodLabels.contains).length;
    if (foodLabelMatches >= 2) {
      return true;
    }
    if (foodLabelMatches >= 1 &&
        (_cookingUnitPattern.hasMatch(text) ||
            _cookingContextKeyword.hasMatch(text))) {
      return true;
    }

    return false;
  }

  static bool _isAddress(String text, Set<String> labels) {
    if (labels.any(_mapLabels.contains)) {
      return true;
    }
    if (text.isEmpty) {
      return false;
    }
    if (_italianStreetPattern.hasMatch(text) ||
        _englishStreetPattern.hasMatch(text)) {
      return true;
    }
    return _addressContextKeyword.hasMatch(text) &&
        RegExp(r'\b\d{1,5}\b').hasMatch(text);
  }

  static bool _isProduct(String text, Set<String> labels) {
    if (text.isNotEmpty) {
      if (_strongShoppingKeyword.hasMatch(text)) {
        return true;
      }
      if (_currencyOrPrice.hasMatch(text) &&
          (_shoppingContextKeyword.hasMatch(text) ||
              labels.any(_productLabels.contains))) {
        return true;
      }
    }

    final productLabelMatches = labels.where(_productLabels.contains).length;
    if (productLabelMatches >= 2) {
      return true;
    }
    if (productLabelMatches >= 1 &&
        text.replaceAll(RegExp(r'\s+'), '').length < 25) {
      return true;
    }

    return false;
  }

  static bool _isNote(String text) {
    if (text.isEmpty) {
      return false;
    }

    final compactLength = text.replaceAll(RegExp(r'\s+'), '').length;
    final nonEmptyLines = text
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .length;

    if (compactLength >= 60) {
      return true;
    }

    if (_bulletLinePattern.allMatches(text).length >= 2) {
      return true;
    }

    if (_noteCueKeyword.hasMatch(text) && nonEmptyLines >= 2) {
      return true;
    }

    return false;
  }
}
