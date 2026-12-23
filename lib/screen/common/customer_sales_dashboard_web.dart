// lib/screen/common/customer_sales_dashboard_web.dart
import 'package:flutter/material.dart';
import 'workspace_card.dart';

class CustomerSalesDashboardWeb extends StatelessWidget {
  final VoidCallback onOpenReception;
  final VoidCallback onOpenConsultation;
  final VoidCallback? onOpenEstimate;

  const CustomerSalesDashboardWeb({
    super.key,
    required this.onOpenReception,
    required this.onOpenConsultation,
    this.onOpenEstimate,
  });

  @override
  Widget build(BuildContext context) {

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '고객 관리 대시보드',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF183D37), letterSpacing: -0.3),
          ),
          const SizedBox(height: 8),
          const Text(
            '고객 접수, 상담 및 견적을 관리합니다.',
            style: TextStyle(fontSize: 13, color: Color(0xFF52635F)),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth >= 1000 ? (box.maxWidth - 24) / 3 : box.maxWidth >= 650 ? (box.maxWidth - 12) / 2 : box.maxWidth;
            return Wrap(spacing: 12, runSpacing: 12, children: [
              SizedBox(
                  width: w,
                  child: workspaceCard(
                    title: '접수 관리',
                    subtitle: '신규 고객 접수, 공실 여부 및 프로젝트 배정 관리',
                    icon: Icons.inbox_outlined,
                    color: const Color(0xFF35685F),
                    onTap: onOpenReception,
                  )),
              SizedBox(
                  width: w,
                  child: workspaceCard(
                    title: '상담 관리',
                    subtitle: '고객 상담 이력, 예약 일정 및 소통 기록 관리',
                    icon: Icons.chat_bubble_outline,
                    color: const Color(0xFF35685F),
                    onTap: onOpenConsultation,
                  )),
              if (onOpenEstimate != null) SizedBox(width: w, child: workspaceCard(title: '견적 관리', subtitle: '견적 작성 및 차수 관리', icon: Icons.request_quote_outlined, color: const Color(0xFF285B51), onTap: onOpenEstimate!)),
            ]);
          }),
        ],
      ),
    );
  }
}
