import 'package:flutter/material.dart';
import '../common/workspace_card.dart';

class ProjectDashboard extends StatelessWidget {
  final bool showExpenses;
  final ValueChanged<String> onOpen;
  const ProjectDashboard({super.key, required this.showExpenses, required this.onOpen});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('프로젝트 대시보드', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFF183D37))),
      const SizedBox(height: 8),
      const Text('계약, 공사 진행, 입금 및 지출을 통합 관리합니다.', style: TextStyle(fontSize: 13)),
      const SizedBox(height: 24),
      LayoutBuilder(builder: (_, box) {
        final w = box.maxWidth >= 650 ? (box.maxWidth - 12) / 2 : box.maxWidth;
        Widget card(String key, String title, String subtitle, IconData icon) => SizedBox(width: w, child: workspaceCard(title: title, subtitle: subtitle, icon: icon, color: const Color(0xFF285B51), onTap: () => onOpen(key)));
        return Wrap(spacing: 12, runSpacing: 12, children: [
          card('list', '프로젝트 목록', '개별 프로젝트 업무 관리', Icons.folder_open_outlined),
          card('overview', '프로젝트 현황', '전체 계약 및 공사·입금 현황', Icons.assignment_outlined),
          card('payments', '입금 관리', '고객 입금 예정 및 확인', Icons.account_balance_wallet_outlined),
          if (showExpenses) card('expenses', '결제내역', '업체 지출 및 지급 관리', Icons.receipt_long_outlined),
        ]);
      }),
    ]),
  );
}
