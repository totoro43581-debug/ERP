import 'package:hoho/service/erp_store.dart';

/// 상담 원본은 변경하지 않고 견적에 필요한 기본정보만 읽는다.
class ConsultationEstimate {
  final Map<String, dynamic> _source;
  ConsultationEstimate(Map<String, dynamic> source)
      : _source = Map.unmodifiable(source);
  String _text(String key) => _source[key]?.toString().trim() ?? '';
  String get id => _text('id');
  String get customer => _text('customerName');
  String get phone =>
      _text('phone1').isEmpty ? _text('phone') : _text('phone1');
  String get space => _text('type').contains('상업') ? '상업공간' : '주거공간';
  String get area => _text('area').replaceFirst(RegExp(r'\s*평$'), '');
  String get email => _text('email');
  String get year => _text('year');
  String get managerId => _text('managerId');
  String get managerName => _text('managerName');
  String get address => [
        _text('address1').isEmpty ? _text('address') : _text('address1'),
        _text('address2').isEmpty ? _text('addressDetail') : _text('address2')
      ].where((v) => v.isNotEmpty).join(' ');
  DateTime? _date(String key) {
    final raw = _source[key];
    final date = raw is Timestamp
        ? raw.toDate()
        : raw is DateTime
            ? raw
            : DateTime.tryParse(_text(key));
    if (date == null) return null;
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  DateTime? get start => _date('constructStart');
  DateTime? get end => _date('constructEnd');
}
