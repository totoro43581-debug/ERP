import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'estimate_amount.dart';
import 'estimate_content.dart';
import 'estimate_summary.dart';
import 'estimate_database.dart';
import 'estimate_header.dart';

class EstimatePreviewDialog extends StatelessWidget {
  final Map<String, dynamic> headerData;
  final EstimateDraft draft;
  final EstimateManager? manager;
  final bool customerMode;

  const EstimatePreviewDialog({
    super.key,
    required this.headerData,
    required this.draft,
    required this.manager,
    required this.customerMode,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(24),
      child: Container(
        width: 860,
        height: 720,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  customerMode ? '고객용 견적서 미리보기' : '매니저용 견적서 미리보기',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => html.window.print(),
                      icon: const Icon(Icons.print, size: 16),
                      label: const Text('PDF 인쇄 / 다운로드'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('닫기'),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),
            Expanded(
              child: SingleChildScrollView(
                child: Container(
                  color: Colors.white,
                  child: Column(
                    children: [
                      EstimateHeader(
                        data: headerData,
                        manager: manager,
                        onManager: (_) {},
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 380,
                        child: EstimateContent(
                          draft: draft,
                          customerMode: customerMode,
                          changed: () {},
                        ),
                      ),
                      const SizedBox(height: 12),
                      EstimateSummary(draft, customerMode: customerMode),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
