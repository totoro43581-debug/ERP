import 'trade_catalog.dart';

class ProjectMarginRow {
  final String category;
  final num customer;
  final num execution;
  const ProjectMarginRow(this.category, this.customer, this.execution);
  num get margin => customer - execution;
  num? get rate => customer > 0 ? margin / customer * 100 : null;
}

class ProjectMargin {
  // Shared trade codes group legacy estimate and vendor categories.
  static List<ProjectMarginRow> calculate(
    List<Map<String,dynamic>> lines,
    List<Map<String,dynamic>> expenses,
  ) {
    final gross = <String,num>{};
    final costs = <String,num>{};
    for (final line in lines) {
      final key = category(line['group']);
      final amount = num.parse(line['amount'].toString());
      gross[key] = (gross[key] ?? 0) + amount;
    }
    for (final expense in expenses) {
      final key = category(expense['category']);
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
