// lib/screen/setting/management_screen_web.dart
import 'package:flutter/material.dart';
import 'vendor_list_screen_web.dart';

class ManagementScreenWeb extends StatefulWidget {
  final VoidCallback onOpenUsers;
  final VoidCallback onOpenRecycleBin;
  final Future<void> Function() onHolidaySync;

  const ManagementScreenWeb({
    super.key,
    required this.onOpenUsers,
    required this.onOpenRecycleBin,
    required this.onHolidaySync,
  });

  @override
  State<ManagementScreenWeb> createState() => _ManagementScreenWebState();
}

class _ManagementScreenWebState extends State<ManagementScreenWeb> {
  bool _showVendors = false;

  @override
  Widget build(BuildContext context) {
    if (_showVendors) {
      return VendorListScreenWeb(
        onBack: () => setState(() => _showVendors = false),
      );
    }

    Widget cardSection({
      required String title,
      required String subtitle,
      required IconData icon,
      required Color color,
      required VoidCallback onTap,
    }) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFDCEEFF)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.black45),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '관리자 대시보드',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          const Text(
            '시스템 설정, 사용자 권한 및 업체 정보를 관리합니다.',
            style: TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 20,
              mainAxisSpacing: 20,
              childAspectRatio: 2.8,
              children: [
                cardSection(
                  title: '업체 관리',
                  subtitle: '철거, 목공, 도배 등 협력 업체 등록 및 계좌 정보 관리',
                  icon: Icons.business_outlined,
                  color: const Color(0xFF2563EB),
                  onTap: () {
                    setState(() => _showVendors = true);
                  },
                ),
                cardSection(
                  title: '이용자 관리',
                  subtitle: '직원 등록, 권한(최고관리자/매니저), 지점 및 공간 권한 설정',
                  icon: Icons.people_outline,
                  color: const Color(0xFF0E7490),
                  onTap: widget.onOpenUsers,
                ),
                cardSection(
                  title: '공휴일 동기화',
                  subtitle: 'Nager.Date API를 통한 공휴일 자동 갱신 및 휴일 캘린더 반영',
                  icon: Icons.event_available_outlined,
                  color: const Color(0xFF16A34A),
                  onTap: () async {
                    await widget.onHolidaySync();
                  },
                ),
                cardSection(
                  title: '휴지통 관리',
                  subtitle: '삭제된 접수 및 상담 데이터 복원 및 영구 삭제 처리',
                  icon: Icons.delete_outline,
                  color: const Color(0xFFDC2626),
                  onTap: widget.onOpenRecycleBin,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
