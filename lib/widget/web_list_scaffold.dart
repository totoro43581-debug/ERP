import 'package:flutter/material.dart';
import 'package:hoho/widget/web_common_button.dart';

part 'list/list_toolbar.dart';

class WebListScaffold extends StatelessWidget {
  final int limit;
  final ValueChanged<int> onLimitChanged;

  final String searchHint;
  final String? searchValue;
  final ValueChanged<String> onSearchChanged;

  final VoidCallback? onDeleteTap;
  final bool showDeleteButton;

  final bool showRegisterButton;
  final VoidCallback? onRegisterTap;

  /// ✅ 필터 슬롯(버튼들)
  final Widget? filters;

  /// ✅ 테이블(리스트) 본문
  final Widget childTable;

  final double minContentWidth;
  final bool fitColumns;
  final bool compactToolbar;
  final Widget? secondaryFilters;

  const WebListScaffold({
    super.key,
    required this.limit,
    required this.onLimitChanged,
    required this.searchHint,
    this.searchValue,
    required this.onSearchChanged,
    this.onDeleteTap,
    this.showDeleteButton = true,
    this.showRegisterButton = false,
    this.onRegisterTap,
    this.filters,
    required this.childTable,
    this.minContentWidth = 0,
    this.fitColumns = false,
    this.compactToolbar = false,
    this.secondaryFilters,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final safeH = c.hasBoundedHeight ? c.maxHeight : 700.0;
        final topBar = _ListToolbar(config: this);
        return SizedBox(
            height: safeH,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: safeH * 0.45),
                    child: SingleChildScrollView(primary: false, child: topBar)),
                const SizedBox(height: 8),
                Expanded(child: _VerticalTable(childTable)),
              ],
            )));
      },
    );
  }
}

// ===================================================================
// 갯수 선택 드롭다운 (박스 처리)
// ===================================================================
class _LimitDropdown extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _LimitDropdown({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      width: 75,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFDDE5E3), width: 1),
      ),
      child: Center(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            isExpanded: true,
            value: value,
            dropdownColor: Colors.white,
            borderRadius: BorderRadius.circular(8),
            icon: const Icon(Icons.arrow_drop_down, size: 20),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
            items: const [
              DropdownMenuItem(value: 10, child: Text('10')),
              DropdownMenuItem(value: 25, child: Text('25')),
              DropdownMenuItem(value: 50, child: Text('50')),
              DropdownMenuItem(value: 100, child: Text('100')),
            ],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ),
    );
  }
}

class ListFilterDivider extends StatelessWidget {
  const ListFilterDivider({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 24, child: VerticalDivider(width: 8, thickness: 1, color: Color(0xffdde5e3)));
}

class ListFilterGroup extends StatelessWidget {
  final List<String> labels;
  final bool compact;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const ListFilterGroup({
    super.key,
    required this.labels,
    this.compact = false,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = List<bool>.generate(labels.length, (i) => i == selectedIndex);

    return Wrap(
        spacing: 4,
        runSpacing: 4,
        children: List.generate(
            labels.length,
            (i) => OutlinedButton(
                style: OutlinedButton.styleFrom(
                    visualDensity: compact ? VisualDensity.standard : null,
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: compact && isSelected[i] ? Colors.white : Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                    side:
                        BorderSide(color: compact ? (isSelected[i] ? const Color(0xff285b51) : const Color(0xffdde5e3)) : (isSelected[i] ? const Color(0xff829994) : const Color(0xffdde5e3))),
                    backgroundColor: compact ? (isSelected[i] ? const Color(0xff285b51) : const Color(0xfff3f6f5)) : (isSelected[i] ? const Color(0xffeaf0ee) : Colors.white)),
                onPressed: () => onChanged(i),
                child: Text(labels[i], style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)))));
  }
}

class _VerticalTable extends StatefulWidget {
  final Widget child;
  const _VerticalTable(this.child);
  @override
  State<_VerticalTable> createState() => _VerticalTableState();
}

class _VerticalTableState extends State<_VerticalTable> {
  final controller = ScrollController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: Scrollbar(
          controller: controller,
          thumbVisibility: false,
          child: SingleChildScrollView(
              controller: controller,
              primary: false,
              child: SizedBox(width: double.infinity, child: widget.child))));
}
