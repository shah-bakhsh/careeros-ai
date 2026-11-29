import 'package:careeros_ai/matching.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes skills and deduplicates', () {
    expect(normalizeSkills([' Dart ', 'dart', '', 'Flutter']), {'dart','flutter'});
  });
  test('full match', () {
    final result = matchJob({'skills':['Dart'],'experience_level':'junior','work_preference':'remote'}, {'required_skills':['dart'],'experience_level':'entry','work_mode':'remote'});
    expect(result.score,100);
    expect(result.missing,isEmpty);
  });
  test('missing skills and no inflated unknown score', () {
    final result = matchJob({'skills':['dart']}, {'required_skills':['Dart','Flutter']});
    expect(result.score,50);
    expect(result.missing,['flutter']);
    expect(matchJob({},{}).score,isNull);
  });
}
