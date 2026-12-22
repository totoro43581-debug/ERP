import 'package:intl/intl.dart';
import 'estimate_catalog.dart';

final _currency = NumberFormat('#,##0.###', 'ko_KR');
String won(num price) => '${_currency.format(price)}원';

String _guessUnit(String spec) {
  const commonUnits = {'개', '평', '평당', 'm', '조', 'EA', '개소', '틀', '짝', '실', '식', '세트', '통', '자', '자당'};
  final trimmed = spec.trim();
  if (commonUnits.contains(trimmed)) {
    return trimmed;
  }
  return '개';
}

bool _parseBool(dynamic val) {
  if (val == true || val == 1 || val == 'true' || val == '1') return true;
  return false;
}

class EstimateLine {
  final String? code;
  String name, unit, description;
  int price;
  num quantity;
  bool isAdditional;
  bool isExcluded;
  EstimateLine(this.code, this.name, this.unit, this.price,
      {this.quantity = 0, this.isAdditional = false, this.description = '', this.isExcluded = false});
  num? baseQuantity;
  int? basePrice;
  int get quantityMilli => (quantity * 1000).round();
  int get amountMilli => isExcluded && baseQuantity == null ? 0 : price * quantityMilli;
  num get deltaAmount => (amountMilli - (basePrice ?? price) * ((baseQuantity ?? 0) * 1000).round()) / 1000;
  String get deltaLabel => baseQuantity == null || deltaAmount == 0 ? '' : ' (${deltaAmount > 0 ? '+' : ''}${won(deltaAmount)})';
  void syncStatus() {
    if (baseQuantity == null) return;
    isAdditional = quantity > baseQuantity!;
    isExcluded = quantity < baseQuantity!;
  }
  bool get custom => code == null;
  num get amount => amountMilli / 1000;
  Map<String, dynamic> serialize(String group) => {
        'group': group,
        'code': code,
        'name': name.trim(),
        'unit': unit.trim(),
        'description': description.trim(),
        'price': price,
        'quantity': quantity,
        'amount': amount,
        if (baseQuantity != null) 'baseQuantity': baseQuantity,
        if (basePrice != null) 'basePrice': basePrice,
        'isAdditional': isAdditional,
        'isExcluded': isExcluded,
      };
}

class EstimateDraft {
  final groups = <String, List<EstimateLine>>{};
  EstimateDraft([List saved = const []]) {
    // 1. Initialize all groups from estimateCatalog
    for (final group in estimateCatalog.entries) {
      groups[group.key] = [
        for (final (code, name, spec, price) in group.value)
          EstimateLine(
            code,
            name,
            _guessUnit(spec),
            price,
            description: _guessUnit(spec) == spec.trim() ? '' : spec,
          )
      ];
    }

    // 2. Merge saved rows into groups cleanly by code or name
    for (final row in saved) {
      final groupName = row['group']?.toString();
      if (groupName == null) continue;
      final list = groups.putIfAbsent(groupName, () => []);

      final code = row['code']?.toString();
      final name = (row['name'] ?? '').toString().trim();

      EstimateLine? target;
      if (code != null && code.isNotEmpty) {
        target = list.where((l) => l.code == code).firstOrNull;
      }
      // Custom rows are independent, even when names match.

      if (target != null) {
        target.name = name.isEmpty ? target.name : name;
        target.quantity = num.tryParse(row['quantity']?.toString() ?? '0') ?? target.quantity;
        target.price = int.tryParse(row['price']?.toString() ?? '0') ?? target.price;
        target.unit = (row['unit'] ?? target.unit).toString();
        target.description = (row['description'] ?? target.description).toString();
        target.isAdditional = _parseBool(row['isAdditional']);
        target.isExcluded = _parseBool(row['isExcluded']);
        target.baseQuantity = num.tryParse('${row['baseQuantity']}');
        target.basePrice = int.tryParse('${row['basePrice']}');
        target.syncStatus();
      } else {
        // Custom or unmatched row
        final line = EstimateLine(
          code == null || code.isEmpty ? null : code,
          name,
          (row['unit'] ?? '개').toString(),
          int.tryParse(row['price']?.toString() ?? '0') ?? 0,
          quantity: num.tryParse(row['quantity']?.toString() ?? '0') ?? 0,
          isAdditional: _parseBool(row['isAdditional']),
          description: (row['description'] ?? '').toString(),
          isExcluded: _parseBool(row['isExcluded']),
        );
        line.baseQuantity = num.tryParse('${row['baseQuantity']}');
        line.basePrice = int.tryParse('${row['basePrice']}');
        line.syncStatus();
        list.add(line);
      }
    }

    // 3. Sort standard and custom lines in each group
    for (final list in groups.values) {
      final standard = list.where((e) => !e.custom).toList()
        ..sort((a, b) => (a.code ?? '').compareTo(b.code ?? ''));
      final custom = list.where((e) => e.custom).toList();
      list
        ..clear()
        ..addAll(standard)
        ..addAll(custom);
    }
  }
  void compareWith(EstimateDraft previous) {
    for (final key in previous.groups.keys) {
      groups.putIfAbsent(key, () => []);
    }
    for (final entry in groups.entries) {
      final old = List<EstimateLine>.of(previous.groups[entry.key] ?? []);
      for (final line in entry.value) {
        final index = old.indexWhere((l) => line.code != null ? l.code == line.code : l.custom && l.name == line.name);
        final match = index < 0 ? null : old.removeAt(index);
        if (line.isExcluded && line.baseQuantity == null) line.quantity = 0;
        line.baseQuantity = match == null ? 0 : (match.isExcluded && match.baseQuantity == null ? 0 : match.quantity);
        line.basePrice = match?.price ?? line.price;
        line.syncStatus();
      }
      for (final match in old) {
        if (match.quantity == 0 || (match.isExcluded && match.baseQuantity == null)) continue;
        final removed = EstimateLine(match.code, match.name, match.unit, match.price, description: match.description);
        removed.baseQuantity = match.quantity;
        removed.basePrice = match.price;
        removed.syncStatus();
        entry.value.add(removed);
      }
    }
  }
  int subtotalMilli(String key) => groups[key]!.fold<int>(0, (sum, line) => sum + line.amountMilli);
  num subtotal(String key) => subtotalMilli(key) / 1000;
  num get total => groups.keys.fold<int>(0, (sum, key) => sum + subtotalMilli(key)) / 1000;
  String? get error {
    for (final group in groups.entries) {
      for (final line in group.value) {
        if (line.custom && line.name.trim().isEmpty) {
          return '${group.key}에서 추가한 품목의 이름을 입력하거나 빈 행을 삭제해 주세요.';
        }
      }
    }
    if (total.abs() > 9007199254740) return '금액이 너무 큽니다. 단가와 수량을 확인해 주세요.';
    return null;
  }

  // 단가는 원본 기준 부가세 포함. 별도 세액을 더하지 않는다.
  Map<String, dynamic> toMap() => {
        'estimateLines': [
          for (final group in groups.entries)
            for (final line in group.value)
              if (line.custom || line.quantity > 0 || line.isAdditional || line.isExcluded) line.serialize(group.key)
        ],
        'estimateTotal': total
      };
}
