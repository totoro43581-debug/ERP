import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hoho/widget/web_common_button.dart';

class WebListScaffold extends StatelessWidget {
  final int limit;
  final ValueChanged<int> onLimitChanged;

  final String searchHint;
  final ValueChanged<String> onSearchChanged;

  final VoidCallback? onDeleteTap;
  final bool showDeleteButton;

  final bool showRegisterButton;
  final VoidCallback? onRegisterTap;

  /// ✅ 필터 슬롯(버튼들)
  final Widget? filters;

  /// ✅ 테이블(리스트) 본문
  final Widget childTable;

  /// ✅ (핵심) 폭 기준
  /// - 기존 구조 유지: 화면별로 "강제 최소폭"이 필요할 때만 사용
  /// - 0이면: 강제 최소폭 없음(콘텐츠가 화면을 넘을 때만 자연 발생)
  final double minContentWidth;
  final bool fitColumns;

  const WebListScaffold({
    super.key,
    required this.limit,
    required this.onLimitChanged,
    required this.searchHint,
    required this.onSearchChanged,
    this.onDeleteTap,
    this.showDeleteButton = true,
    this.showRegisterButton = false,
    this.onRegisterTap,
    this.filters,
    required this.childTable,
    this.minContentWidth = 0,
    this.fitColumns = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final double rawW = c.maxWidth;
        final double safeW =
            (rawW.isFinite && rawW > 0) ? rawW : 1200.0; // ✅ 수정26차

        final double rawH = c.maxHeight;
        final double safeH =
            (rawH.isFinite && rawH > 0) ? rawH : 700.0; // ✅ 수정26차

        final minW = math.max(minContentWidth, safeW);
        final topBar = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  primary: false,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (showDeleteButton)
                        WebCommonButton.pill(
                          text: '삭제',
                          onPressed: onDeleteTap,
                          type: WebButtonType.delete,
                          minWidth: 64,
                          height: 28,
                        ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 75,
                        height: 28,
                        child: _LimitDropdown(value: limit, onChanged: onLimitChanged),
                      ),
                      if (filters != null) ...[
                        const SizedBox(width: 6),
                        filters!,
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 200,
                    height: 30,
                    child: TextField(
                      onChanged: onSearchChanged,
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: searchHint,
                        hintStyle: const TextStyle(fontSize: 13),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 0),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                        suffixIcon: const Icon(Icons.search, size: 18),
                      ),
                    ),
                  ),
                  if (showRegisterButton) ...[
                    const SizedBox(width: 8),
                    WebCommonButton.pill(
                      text: '등록',
                      onPressed: onRegisterTap,
                      type: WebButtonType.register,
                      minWidth: 64,
                      height: 28,
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
        return SizedBox(
            height: safeH,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: safeH * 0.55),
                    child:
                        SingleChildScrollView(primary: false, child: topBar)),
                const Divider(height: 1),
                Expanded(
                    child: fitColumns
                        ? SingleChildScrollView(
                            primary: false,
                            child: SizedBox(width: safeW, child: childTable))
                        : _TableScroll(minWidth: minW, child: childTable)),
              ],
            ));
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
      height: 28,
      width: 75,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFDCEEFF), width: 1),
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
              fontWeight: FontWeight.w700,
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

class _TableScroll extends StatefulWidget {
  const _TableScroll({required this.child, required this.minWidth});
  final Widget child;
  final double minWidth;
  @override
  State<_TableScroll> createState() => _TableScrollState();
}

class _TableScrollState extends State<_TableScroll> {
  final vertical = ScrollController();
  final horizontal = ScrollController();
  @override
  void dispose() {
    vertical.dispose();
    horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: Scrollbar(
          controller: horizontal,
          thumbVisibility: true,
          notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
          child: Scrollbar(
              controller: vertical,
              thumbVisibility: true,
              notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
              child: SingleChildScrollView(
                  controller: vertical,
                  primary: false,
                  child: SingleChildScrollView(
                      controller: horizontal,
                      primary: false,
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                          constraints:
                              BoxConstraints(minWidth: widget.minWidth),
                          child: widget.child))))));
}

class ListFilterGroup extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const ListFilterGroup({super.key, 
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected =
        List<bool>.generate(labels.length, (i) => i == selectedIndex);

    return Wrap(
        spacing: 1,
        runSpacing: 3,
        children: List.generate(
            labels.length,
            (i) => OutlinedButton(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5)),
                    side: BorderSide(
                        color: isSelected[i]
                            ? Colors.black
                            : const Color(0xffdceeff)),
                    backgroundColor:
                        isSelected[i] ? const Color(0xffdceeff) : Colors.white),
                onPressed: () => onChanged(i),
                child: Text(labels[i],
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700)))));
  }
}
