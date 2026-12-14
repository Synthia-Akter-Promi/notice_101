import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_101/features/notices/domain/notice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mock asset contains 12 notices that match the domain model', () async {
    final json = await rootBundle.loadString('assets/mock/notices.json');
    final payload = jsonDecode(json) as Map<String, dynamic>;
    final notices = (payload['notices'] as List<dynamic>)
        .map((item) => Notice.fromJson(item as Map<String, dynamic>))
        .toList();

    expect(notices, hasLength(12));
    expect(notices.every((notice) => notice.titleEn.isNotEmpty), isTrue);
    expect(notices.every((notice) => notice.titleBn.isNotEmpty), isTrue);
  });
}
