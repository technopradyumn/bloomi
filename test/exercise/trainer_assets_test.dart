import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every enabled exercise has its own male and female Lottie file', () {
    final catalogFile = File('assets/data/exercises.json');
    expect(catalogFile.existsSync(), isTrue);

    final decoded =
        jsonDecode(catalogFile.readAsStringSync()) as Map<String, dynamic>;
    final exercises = decoded['exercises'] as List<dynamic>;
    expect(exercises.length, 116);

    final missing = <String>[];
    for (final raw in exercises) {
      final ex = raw as Map<String, dynamic>;
      final id = ex['id'] as String;
      final enabled = ex['enabled'] as bool? ?? true;
      if (!enabled) continue;

      final maleFile = File('assets/trainer/male/front/$id.json');
      final femaleFile = File('assets/trainer/female/front/$id.json');
      if (!maleFile.existsSync()) missing.add(maleFile.path);
      if (!femaleFile.existsSync()) missing.add(femaleFile.path);
    }

    expect(
      missing,
      isEmpty,
      reason: 'Missing Lottie files for enabled exercises:\n${missing.join('\n')}',
    );
  });
}
