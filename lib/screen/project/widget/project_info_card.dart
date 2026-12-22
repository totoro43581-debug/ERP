import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ProjectInfoGridCard extends StatelessWidget {
  final Map<String, dynamic> projectData;
  final VoidCallback? onChangeMainManager;
  final VoidCallback? onChangeSubManager;
  final VoidCallback? onChangeDesigner;
  final VoidCallback? onEditAccessCode;

  // Backwards compatibility fields
  final String? customerName;
  final String? address;
  final String? area;
  final String? managerName;
  final String? period;
  final String? phone;

  const ProjectInfoGridCard({
    super.key,
    required this.projectData,
    this.onChangeMainManager,
    this.onChangeSubManager,
    this.onChangeDesigner,
    this.onEditAccessCode,
    this.customerName,
    this.address,
    this.area,
    this.managerName,
    this.period,
    this.phone,
  });

  @override
  Widget build(BuildContext context) {
    String s(dynamic v) => (v ?? '').toString();
    final pCustomerName = customerName ?? s(projectData['customerName']).ifEmpty('미정');
    final pPhone = phone ?? s(projectData['phone1']).ifEmpty(s(projectData['phone'])).ifEmpty('010-0000-0000');
    final pAddress = address ?? (s(projectData['address1']).isNotEmpty ? '${s(projectData['address1'])} ${s(projectData['address2'])}'.trim() : s(projectData['address']));
    final pArea = area ?? s(projectData['area']).ifEmpty('—');

    final mainManager = managerName ?? s(projectData['siteMainName']).ifEmpty(s(projectData['managerName'])).ifEmpty('미지정');
    final subManager = s(projectData['siteSubName']).ifEmpty('미지정');
    final designer = s(projectData['designerName']).ifEmpty('미지정');

    final accessFront = s(projectData['accessFront']);
    final accessUnit = s(projectData['accessUnit']);
    final accessText = (accessFront.isNotEmpty || accessUnit.isNotEmpty)
        ? '현관: ${accessFront.ifEmpty("-")}, 세대: ${accessUnit.ifEmpty("-")}'
        : (s(projectData['accessCode']).isNotEmpty ? s(projectData['accessCode']) : '—');

    final startDate = s(projectData['constructStart']).split('T').first.ifEmpty('2026.10.12');
    final endDate = s(projectData['constructEnd']).split('T').first.ifEmpty('2026.10.31');
    final pPeriod = period ?? '$startDate ~ $endDate (총 3주)';

    Widget infoRow(String label, Widget content, {Widget? extra}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 90,
              child: Text(label, style: const TextStyle(fontSize: 14, color: Color(0xFF66736F))),
            ),
            Expanded(child: content),
            if (extra != null) extra,
          ],
        ),
      );
    }

    Widget editBtn(VoidCallback? onPressed) {
      if (onPressed == null) return const SizedBox.shrink();
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(50, 26),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          textStyle: const TextStyle(fontSize: 13),
        ),
        child: const Text('변경'),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xffDDE5E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: infoRow('고객명', Text(pCustomerName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)))),
              const SizedBox(width: 24),
              Expanded(child: infoRow('주소', Text(pAddress, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)))),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: infoRow('면적', Text(pArea, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)))),
              const SizedBox(width: 24),
              Expanded(child: infoRow('기간', Text(pPeriod, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)))),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: infoRow('연락처', Text(pPhone, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)))),
              const SizedBox(width: 24),
              Expanded(
                child: infoRow(
                  '출입번호',
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: accessText));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('출입번호가 클립보드에 복사되었습니다.')),
                            );
                          },
                          child: Row(
                            children: [
                              Expanded(child: Text(accessText, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF285B51)))),
                              const SizedBox(width: 4),
                              const Icon(Icons.copy, size: 13, color: Color(0xFF285B51)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: onEditAccessCode,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(50, 26),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: const TextStyle(fontSize: 13),
                        ),
                        child: const Text('수정'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: infoRow('현장 담당자', Row(children: [Text(mainManager, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)), const SizedBox(width: 8), editBtn(onChangeMainManager)]))),
              const SizedBox(width: 24),
              Expanded(child: infoRow('현장 부담당자', Row(children: [Text(subManager, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)), const SizedBox(width: 8), editBtn(onChangeSubManager)]))),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: infoRow('디자이너', Row(children: [Text(designer, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)), const SizedBox(width: 8), editBtn(onChangeDesigner)]))),
              const SizedBox(width: 24),
              const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ],
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}
