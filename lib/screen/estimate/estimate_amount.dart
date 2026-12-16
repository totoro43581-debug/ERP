import 'package:intl/intl.dart';
import 'estimate_catalog.dart';

final _currency = NumberFormat('#,##0', 'ko_KR');
String won(int price) => '${_currency.format(price)}원';

class EstimateLine {
  final String? code;
  String name, unit;
  int price;
  num quantity;
  EstimateLine(this.code, this.name, this.unit, this.price,
      [this.quantity = 0]);
  bool get custom => code == null;
  int get amount => (price * quantity).round();
  Map<String, dynamic> serialize(String group) => {
        'group': group,
        'code': code,
        'name': name.trim(),
        'unit': unit.trim(),
        'price': price,
        'quantity': quantity,
        'amount': amount
      };
}

class EstimateDraft {
  final groups = <String, List<EstimateLine>>{};
  EstimateDraft([List saved = const []]) {
    final codes = {
      for (final item in saved)
        if (item['code'] != null) item['code']
    };
    for (final group in estimateCatalog.entries) {
      groups[group.key] = [
        for (final (code, name, unit, price) in group.value)
          if (!codes.contains(code)) EstimateLine(code, name, unit, price)
      ];
    }
    for (final row in saved) {
      final list = groups.putIfAbsent(row['group'], () => []);
      final line = EstimateLine(
          row['code'], row['name'], row['unit'], row['price'], row['quantity']);
      list.add(line);
    }
    for (final list in groups.values) {
      final standard = list.where((e) => !e.custom).toList()
        ..sort((a, b) => a.code!.compareTo(b.code!));
      final custom = list.where((e) => e.custom).toList();
      list
        ..clear()
        ..addAll(standard)
        ..addAll(custom);
    }
  }
  int subtotal(String key) =>
      groups[key]!.fold<int>(0, (sum, line) => sum + line.amount);
  int get total => groups.keys.fold<int>(0, (sum, key) => sum + subtotal(key));
  String? get error {
    for (final group in groups.entries) {
      for (final line in group.value) {
        if (line.custom && line.name.trim().isEmpty) {
          return '${group.key}에서 추가한 품목의 이름을 입력하거나 빈 행을 삭제해 주세요.';
        }
      }
    }
    if (total > 9007199254740991) return '금액이 너무 큽니다. 단가와 수량을 확인해 주세요.';
    return null;
  }

  // 단가는 원본 기준 부가세 포함. 별도 세액을 더하지 않는다.
  Map<String, dynamic> toMap() => {
        'estimateLines': [
          for (final group in groups.entries)
            for (final line in group.value)
              if (line.custom || line.quantity > 0) line.serialize(group.key)
        ],
        'estimateTotal': total
      };
}
