import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

/// ⚠️ 공공데이터포털 서비스키 (URL 인코딩된 키)
const String _serviceKey = '여기에_서비스키_입력';

class HolidaySyncService {
  /// 특정 연도의 공휴일을 Firestore에 저장
  static Future<void> syncYear(int year) async {
    for (int month = 1; month <= 12; month++) {
      await _syncMonth(year, month);
    }
  }

  static Future<void> _syncMonth(int year, int month) async {
    final url =
        'https://apis.data.go.kr/B090041/openapi/service/SpcdeInfoService/getRestDeInfo'
        '?ServiceKey=$_serviceKey'
        '&solYear=$year'
        '&solMonth=${month.toString().padLeft(2, '0')}'
        '&numOfRows=50'
        '&_type=json';

    final res = await http.get(Uri.parse(url));
    if (res.statusCode != 200) {
      throw Exception('공휴일 API 실패: ${res.statusCode}');
    }

    final body = json.decode(res.body);
    final items = body['response']?['body']?['items']?['item'];

    if (items == null) return;

    final list = items is List ? items : [items];
    final batch = FirebaseFirestore.instance.batch();

    for (final it in list) {
      final locdate = it['locdate']; // YYYYMMDD
      final name = it['dateName'];
      final isHoliday = it['isHoliday'] == 'Y';

      final y = int.parse(locdate.substring(0, 4));
      final m = int.parse(locdate.substring(4, 6));
      final d = int.parse(locdate.substring(6, 8));

      final date = DateTime(y, m, d);
      final docId =
          '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';

      final ref =
      FirebaseFirestore.instance.collection('holidays').doc(docId);

      batch.set(ref, {
        'date': Timestamp.fromDate(date),
        'name': name,
        'isPublic': isHoliday,
        'source': 'manual-sync',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    await batch.commit();
  }
}
