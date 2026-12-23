// lib/screen/common/customer_sales_dashboard_web.dart
import 'package:flutter/material.dart';

class CustomerSalesDashboardWeb extends StatelessWidget {
  final VoidCallback onOpenReception;
  final VoidCallback onOpenConsultation;

  const CustomerSalesDashboardWeb({
    super.key,
    required this.onOpenReception,
    required this.onOpenConsultation,
  });

  @override
  Widget build(BuildContext context) {

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '고객 영업 대시보드',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF183D37), letterSpacing: -0.3),
          ),
          const SizedBox(height: 8),
          const Text(
            '고객 접수 및 상담 일정을 관리합니다.',
            style: TextStyle(fontSize: 13, color: Color(0xFF52635F)),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth >= 800 ? (box.maxWidth - 12) / 2 : box.maxWidth;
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
            ]);
          }),
        ],
      ),
    );
  }
}
