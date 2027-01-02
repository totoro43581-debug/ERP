import 'trade_catalog.dart';

class ProjectMarginRow {
  final String category;
  final num customer;
  final num execution;
  const ProjectMarginRow(this.category, this.customer, this.execution);
  num get margin => customer - execution;
  num? get rate => customer > 0 ? margin / customer * 100 : null;
  num get executionDifference => execution - customer;
  num? get executionDifferenceRate => ProjectMargin.executionRate(customer, execution);
}

class ProjectMargin {
  /// Operational display policy: no registered execution cost means 0%.
  /// A positive cost without a customer price has no defined denominator.
  static num? executionRate(num? customer, num? execution) {
    if (customer == null || execution == null || customer <= 0) return null;
    if (execution == 0) return 0;
    return (execution - customer) / customer * 100;
  }

  // Shared trade codes group legacy estimate and vendor categories.
  static List<ProjectMarginRow> calculate(
    List<Map<String,dynamic>> lines,
    List<Map<String,dynamic>> expenses,
  ) {
    final gross = <String,num>{};
    final costs = <String,num>{};
    for (final line in lines) {
      final group=(line['group']??'').toString().trim();
      final itemCode=(line['code']??'').toString();
      final mapped=TradeCatalog.estimateCodeFor(itemCode,group);
      final key=mapped==null?(group.isEmpty?'미분류':'미연결: $group'):TradeCatalog.label(mapped);
      final amount = num.parse(line['amount'].toString());
      gross[key] = (gross[key] ?? 0) + amount;
    }
    for (final expense in expenses) {
      final code=(expense['trade_code']??'').toString().trim();
      final stored=(expense['trade_name']??'').toString().trim();
      final key=code.isEmpty?category(expense['category']):TradeCatalog.groups.containsKey(code)?TradeCatalog.label(code):stored.isNotEmpty?stored:'미연결 공종: $code';
      costs[key] = (costs[key] ?? 0) + num.parse(expense['supply'].toString());
    }
    return [
      for (final key in {...gross.keys, ...costs.keys})
        ProjectMarginRow(key, (gross[key] ?? 0) * 10 / 11, costs[key] ?? 0),
    ];
  }

  static String category(dynamic value) {
    final name = (value ?? '').toString().trim();
    if (name.isEmpty) return '미분류';
    final code = TradeCatalog.codeFor(name);
    return code == null ? '미연결: $name' : TradeCatalog.label(code);
  }
}
