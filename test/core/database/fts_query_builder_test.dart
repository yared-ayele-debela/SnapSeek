import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/fts_query_builder.dart';

void main() {
  group('FtsQueryBuilder', () {
    test('returns null for empty, whitespace, or punctuation-only queries', () {
      expect(FtsQueryBuilder.build(''), isNull);
      expect(FtsQueryBuilder.build('   \t\n  '), isNull);
      expect(FtsQueryBuilder.build('""" --- *** ::: () ^'), isNull);
    });

    test('builds prefix queries for single and multiple words', () {
      expect(FtsQueryBuilder.build('receipt'), '"receipt"*');
      expect(
        FtsQueryBuilder.build('  via   roma  12  '),
        '"via"* "roma"* "12"*',
      );
    });

    test('escapes FTS5 operators and special symbols safely', () {
      expect(
        FtsQueryBuilder.build('NOT (foo:bar) OR "baz*"'),
        '"NOT"* "foo"* "bar"* "OR"* "baz"*',
      );
      expect(
        FtsQueryBuilder.build('user@example.com'),
        '"user"* "example"* "com"*',
      );
    });

    test('preserves accented Unicode letters for remove_diacritics matching', () {
      expect(
        FtsQueryBuilder.build('caffè perché più'),
        '"caffè"* "perché"* "più"*',
      );
    });
  });
}
