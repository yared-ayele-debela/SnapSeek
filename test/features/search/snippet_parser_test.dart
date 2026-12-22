import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/features/search/domain/search_models.dart';

void main() {
  group('SnippetParser', () {
    test('returns empty list for empty snippet', () {
      expect(SnippetParser.parse(''), isEmpty);
    });

    test('parses plain text without highlight markers', () {
      expect(
        SnippetParser.parse('Plain snippet text'),
        const [
          SnippetSegment(text: 'Plain snippet text', isHighlighted: false),
        ],
      );
    });

    test('parses multiple highlighted spans accurately', () {
      expect(
        SnippetParser.parse(
          '…TOTALE [[EUR]] 18.40 at [[Caffè]] Roma…',
          startMarker: '[[',
          endMarker: ']]',
        ),
        const [
          SnippetSegment(text: '…TOTALE ', isHighlighted: false),
          SnippetSegment(text: 'EUR', isHighlighted: true),
          SnippetSegment(text: ' 18.40 at ', isHighlighted: false),
          SnippetSegment(text: 'Caffè', isHighlighted: true),
          SnippetSegment(text: ' Roma…', isHighlighted: false),
        ],
      );
    });

    test('handles unclosed highlight marker safely', () {
      expect(
        SnippetParser.parse(
          'Prefix [[highlighted tail',
          startMarker: '[[',
          endMarker: ']]',
        ),
        const [
          SnippetSegment(text: 'Prefix ', isHighlighted: false),
          SnippetSegment(text: 'highlighted tail', isHighlighted: true),
        ],
      );
    });
  });
}
