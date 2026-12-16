// lib/widget/timeline/timeline_dialog.dart
// ============================================================
// TimelineDialog
// - 수정1차: 상세 화면에서 공통으로 호출 가능한 타임라인 팝업
// - 내부에서 TimelineUtils.buildReceptionTimelineItems 사용
// ============================================================

import 'package:flutter/material.dart';
import 'timeline_utils.dart';

class TimelineDialog {
  static void showReceptionTimeline({
    required BuildContext context,
    required Map<String, dynamic> data,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return Dialog(
          insetPadding: const EdgeInsets.all(24),
          backgroundColor: Colors.white,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960, maxHeight: 640),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '상담 타임라인',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      child: _TimelineBody(data: data),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('닫기'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TimelineBody extends StatelessWidget {
  final Map<String, dynamic> data;
  const _TimelineBody({required this.data});

  @override
  Widget build(BuildContext context) {
    final items = TimelineUtils.buildReceptionTimelineItems(data);

    if (items.isEmpty) {
      return const Center(
        child: Text('타임라인 정보가 없습니다.', style: TextStyle(color: Colors.black)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('타임라인', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Column(
          children: List.generate(items.length, (i) {
            final e = items[i];
            final last = i == items.length - 1;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 30,
                  child: Column(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: last ? Colors.black : Colors.black,
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (!last)
                        Container(
                          width: 2,
                          height: 40,
                          color: const Color(0xFFDCEEFF),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          TimelineUtils.fmtDateTime(e.date),
                          style: const TextStyle(fontSize: 12, color: Colors.black),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          e.title,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        if (e.description != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              e.description!,
                              style: const TextStyle(fontSize: 13, color: Color(0xFF000000)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }
}
