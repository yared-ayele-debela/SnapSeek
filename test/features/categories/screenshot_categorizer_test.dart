import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/features/categories/domain/screenshot_categorizer.dart';
import 'package:snapseek/features/categories/domain/screenshot_category.dart';

void main() {
  group('ScreenshotCategory', () {
    test('parses db values and display names with safe fallback', () {
      expect(
        ScreenshotCategory.fromDbValue('codes_and_passwords'),
        ScreenshotCategory.codesAndPasswords,
      );
      expect(
        ScreenshotCategory.fromDbValue('Receipts'),
        ScreenshotCategory.receipts,
      );
      expect(
        ScreenshotCategory.fromDbValue('unknown_value'),
        ScreenshotCategory.other,
      );
    });
  });

  group('ScreenshotCategorizer — Codes & Passwords', () {
    test('detects English and Italian OTP / verification codes', () {
      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Your verification code is 482910. Valid for 5 minutes.',
        ),
        ScreenshotCategory.codesAndPasswords,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Il tuo codice di verifica è 739104 per accedere.',
        ),
        ScreenshotCategory.codesAndPasswords,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'PIN: 4910',
        ),
        ScreenshotCategory.codesAndPasswords,
      );
    });

    test('detects Wi-Fi credentials and recovery codes', () {
      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Wi-Fi Password: CoffeeHouse2026!',
        ),
        ScreenshotCategory.codesAndPasswords,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Salva questi codici di recupero in un luogo sicuro.',
        ),
        ScreenshotCategory.codesAndPasswords,
      );
    });

    test('does NOT classify a bare 4–8 digit number without nearby keyword', () {
      expect(
        ScreenshotCategorizer.classify(ocrText: '482910'),
        ScreenshotCategory.other,
      );
      expect(
        ScreenshotCategorizer.classify(ocrText: '1234'),
        ScreenshotCategory.other,
      );
      expect(
        ScreenshotCategorizer.classify(ocrText: '84920193'),
        ScreenshotCategory.other,
      );

      // Keyword far away (> 60 chars) should not trigger code classification.
      final farAway = 'code ${'x ' * 45}482910';
      expect(
        ScreenshotCategorizer.classify(ocrText: farAway),
        isNot(ScreenshotCategory.codesAndPasswords),
      );
    });

    test('does NOT misclassify Italian Codice Fiscale on receipts as a secret code', () {
      expect(
        ScreenshotCategorizer.classify(
          ocrText:
              'SUPERMERCATO CONAD\nCodice Fiscale 01234567\nTOTALE EUR 24,90\nIVA 10%',
        ),
        ScreenshotCategory.receipts,
      );
    });
  });

  group('ScreenshotCategorizer — Receipts', () {
    test('detects Italian and English receipts', () {
      expect(
        ScreenshotCategorizer.classify(
          ocrText:
              'Bar Centrale\nScontrino Fiscale\nCaffè 1,20\nTOTALE € 4,50\nIVA 22%',
        ),
        ScreenshotCategory.receipts,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Coffee Shop\nSubtotal \$8.50\nTax \$0.75\nTotal \$9.25',
        ),
        ScreenshotCategory.receipts,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: '',
          labels: const ['Receipt', 'Paper'],
        ),
        ScreenshotCategory.receipts,
      );
    });

    test('does not match generic word total without price or receipt cue', () {
      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Total silence in the mountains',
        ),
        ScreenshotCategory.other,
      );
    });
  });

  group('ScreenshotCategorizer — Recipes', () {
    test('detects Italian and English recipes and low-text food photos', () {
      expect(
        ScreenshotCategorizer.classify(
          ocrText:
              'Pasta alla Carbonara\nIngredienti:\n- 320g spaghetti\n- 150g guanciale\nPreparazione: cuocere 10 minuti',
        ),
        ScreenshotCategory.recipes,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText:
              'Banana Bread\n2 cups flour, 1 tsp baking soda\nBake in oven at 180°C for 45 minutes',
        ),
        ScreenshotCategory.recipes,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: '',
          labels: const ['Food', 'Dish', 'Pasta'],
        ),
        ScreenshotCategory.recipes,
      );
    });
  });

  group('ScreenshotCategorizer — Addresses', () {
    test('detects Italian Via/Piazza, English street addresses, and maps', () {
      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Trattoria Da Mario\nVia Garibaldi 42, 20121 Milano',
        ),
        ScreenshotCategory.addresses,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Incontro in Piazza Navona 15, Roma',
        ),
        ScreenshotCategory.addresses,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Blue Bottle Coffee\n123 Main Street, Open now',
        ),
        ScreenshotCategory.addresses,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: '12 min walk',
          labels: const ['Map'],
        ),
        ScreenshotCategory.addresses,
      );
    });
  });

  group('ScreenshotCategorizer — Products', () {
    test('detects Italian/English store pages and visual product screenshots', () {
      expect(
        ScreenshotCategorizer.classify(
          ocrText:
              'Nike Air Max\nPrezzo € 129,99\nTaglia 42\nAggiungi al carrello\nSpedizione gratuita',
        ),
        ScreenshotCategory.products,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: 'Sony WH-1000XM5\n\$349.00 · In stock\nAdd to cart',
        ),
        ScreenshotCategory.products,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText: '€ 89',
          labels: const ['Shoe', 'Footwear', 'Sneaker'],
        ),
        ScreenshotCategory.products,
      );
    });
  });

  group('ScreenshotCategorizer — Notes & Other', () {
    test('classifies longer text and checklists as notes', () {
      expect(
        ScreenshotCategorizer.classify(
          ocrText:
              'Appunti riunione di progetto:\n- Definire architettura database\n- Scrivere i test unitari\n- Preparare la demo Android',
        ),
        ScreenshotCategory.notes,
      );

      expect(
        ScreenshotCategorizer.classify(
          ocrText:
              'Remember to read the architecture chapter before Friday and compare the tradeoffs between local indexing and cloud sync.',
        ),
        ScreenshotCategory.notes,
      );
    });

    test('falls back to other for sparse unrecognized screenshots', () {
      expect(
        ScreenshotCategorizer.classify(ocrText: ''),
        ScreenshotCategory.other,
      );
      expect(
        ScreenshotCategorizer.classify(ocrText: 'Hello there!'),
        ScreenshotCategory.other,
      );
    });
  });
}
