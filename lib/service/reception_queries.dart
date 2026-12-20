import 'package:supabase_flutter/supabase_flutter.dart';
import 'erp_store.dart';
import '../widget/list/web_list_utils.dart';

String digits(Object? value) => (value ?? '').toString().replaceAll(RegExp('[^0-9]'), '');
bool customerRecord(ErpData d) => d['isVendor'] != true && d['isDeleted'] != true;
const queues = ['전체', '신규', '미배정', '오늘상담', '재연락', '일정경과'];
const receptionKeys = {
  '번호': 'createdAt',
  '공실여부': 'emptyStatus',
  '상담예약일': 'reservationDateTime',
  '상담방법': 'consultMethod',
  '접수일자': 'createdAt',
  '접수유형': 'receptionSource',
  '프로젝트명': 'project',
  '동/호수': 'address2',
  '평수': 'area',
  '고객명': 'customerName',
  '연락처': 'phone1',
  '상담/계약': 'managerName',
  '연락상태': 'contactState'
};
String contactOf(ErpData d) =>
    d['contactState']?.toString() ??
    (d['status'] == 'hold'
        ? '보류'
        : d['status'] == 'cancel'
            ? '취소'
            : WebListUtils.isAssigned(d)
                ? '상담전환'
                : '신규접수');
String ymd(DateTime date) => date.toIso8601String().split('T').first;

class ReceptionQueries {
  final _cache = <String, Future<List<ErpData>>>{};
  bool _legacy = false;
  void clear() => _cache.clear();
  Future<List<ErpData>> _read(String kind) => _cache.putIfAbsent(kind, () async {
        try {
          final snapshot = await ErpStore.instance.collection(kind).get();
          return [
            for (final doc in snapshot.docs)
              if (customerRecord(doc.data())) {...doc.data(), 'id': doc.id}
          ];
        } catch (_) {
          _cache.remove(kind);
          rethrow;
        }
      });
  Future<ErpData?> _rpc(ErpData options) async {
    if (_legacy) return null;
    try {
      final raw = await Supabase.instance.client.rpc('hoho_reception_query', params: {'opts': options});
      if (raw is Map<String, dynamic>) return decodeValue(raw) as ErpData;
    } on PostgrestException catch (e) {
      if (e.code != 'PGRST202') rethrow;
    }
    _legacy = true;
    return null;
  }

  Future<List<ErpData>> lookup(String phone,
      {String name = '', bool estimates = false, String? selected}) async {
    final result = await _rpc(
        {'mode': estimates ? 'estimates' : 'duplicates', 'phone': phone, 'name': name, 'selected': selected});
    if (result != null) return (result['rows'] as List).cast<ErpData>();
    final all = await _read(estimates ? 'estimates' : 'receptions');
    return all
        .where((d) =>
            (phone.isNotEmpty && digits(d['phone1'] ?? d['phone']) == phone) ||
            (estimates &&
                ((name.isNotEmpty && d['customerName']?.toString().toLowerCase() == name.toLowerCase()) ||
                    d['id'] == selected)))
        .toList();
  }

  Future<List<ErpData>> callbackAlerts(String? userId) async {
    if (userId == null) return [];
    final now = DateTime.now();
    final all = await _read('receptions');
    return all.where((d) {
      if (contactOf(d) != '재연락예정' ||
          ['cancel', 'hold', 'done', 'contract', 'construct'].contains(d['status'])) return false;
      final owner = (d['managerId'] ?? '').toString();
      if (owner.isNotEmpty ? owner != userId : d['firstCounselorId'] != userId) return false;
      final at = DateTime.tryParse('${d['callbackAt'] ?? ''}');
      return at != null && !at.isAfter(now.add(const Duration(minutes: 30)));
    }).toList();
  }

  Future<ErpData> page(ErpData o) async {
    // Keep the existing RPC for its supported queues. Calculate overdue
    // using the existing cached read path, without requiring a DB migration.
    final overdueOnly = o['queue'] == queues.length - 1;
    final result = overdueOnly ? null : await _rpc(o);
    final now = DateTime.now();
    final all = await _read('receptions');
    final counts = List.filled(queues.length, 0);
    final rows = <ErpData>[];
    for (final d in all) {
      final date = ymd(WebListUtils.pickCreatedAt(d).toLocal());
      final type = d['spaceType'] ?? d['type'] ?? d['space'] ?? '';
      final branch = (d['branch'] ?? '').toString().replaceAll('·', '').replaceFirst(RegExp('점\$'), '');
      if (!type.toString().contains(o['space']) ||
          (o['branch'] != '' &&
              branch != o['branch'] &&
              !(o['branch'] == '시지경산' && ['경산', '시지'].contains(branch)))) continue;
      if (date.compareTo(o['from']) < 0 || date.compareTo(o['to']) > 0) continue;
      final contact = contactOf(d);
      if (![
        'project',
        'projectName',
        'address1',
        'address2',
        'customerName',
        'phone1',
        'phone2',
        'branch',
        'managerName',
        'contactState'
      ].any((k) => (d[k] ?? '').toString().toLowerCase().contains(o['q']))) continue;
      final active = !['취소', '보류'].contains(contact) &&
          !['cancel', 'hold', 'done', 'contract', 'construct'].contains(d['status']);
      bool elapsed(Object? value) {
        final date = value is Timestamp ? value.toDate() : DateTime.tryParse('${value ?? ''}');
        return date != null && date.isBefore(now);
      }
      final overdue = active && (
          (contact == '상담예약' && elapsed(d['reservationDateTime'])) ||
          (contact == '재연락예정' && elapsed(d['callbackAt'])));
      final flags = [
        true,
        active && contact == '신규접수' && !WebListUtils.isAssigned(d),
        active && !WebListUtils.isAssigned(d),
        active && '${d['reservationDateTime']}'.startsWith(o['today']),
        active && contact == '재연락예정',
        overdue
      ];
      for (int i = 0; i < flags.length; i++) {
        if (flags[i]) counts[i]++;
      }
      if (flags[o['queue']]) rows.add({...d, 'contactState': contact});
    }
    if (result != null) {
      final existing = (result['counts'] as List).take(queues.length - 1).toList();
      return {...result, 'counts': [...existing, counts.last]};
    }
    final key = o['sort'];
    String value(ErpData d) =>
        key == 'createdAt' ? WebListUtils.pickCreatedAt(d).toIso8601String() : (d[key] ?? '').toString();
    rows.sort((a, b) {
      final x = value(a), y = value(b);
      final n = key == 'area'
          ? (double.tryParse(x.replaceAll('평', '')) ?? 0)
              .compareTo(double.tryParse(y.replaceAll('평', '')) ?? 0)
          : x.compareTo(y);
      return n == 0
          ? a['id'].toString().compareTo(b['id'])
          : o['asc']
              ? n
              : -n;
    });
    return {'counts': counts, 'rows': rows.skip(o['offset']).take(o['limit']).toList()};
  }
}
