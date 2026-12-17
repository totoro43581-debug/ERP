import 'package:flutter/material.dart';

class ProjectInfoGridCard extends StatelessWidget {
  final String customerName;
  final String address;
  final String area;
  final String managerName;
  final String period;
  final String phone;

  const ProjectInfoGridCard({
    super.key,
    required this.customerName,
    required this.address,
    required this.area,
    required this.managerName,
    required this.period,
    required this.phone,
  });

  @override
  Widget build(BuildContext context) {
    Widget infoRow(String label, Widget content, {Widget? extra}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 90,
              child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
            ),
            Expanded(child: content),
            if (extra != null) extra,
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffdceeff)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                infoRow('고객명', Text(customerName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow('주소', Text(address, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow('면적', Text(area, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow(
                  '현장 담당자',
                  Row(
                    children: [
                      Text(managerName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {},
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(50, 26),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: const TextStyle(fontSize: 11),
                        ),
                        child: const Text('변경'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 40),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                infoRow('기간', Text(period, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow('연락처', Text(phone, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                infoRow('출입번호', const Text('—', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProjectActionButtonsCard extends StatelessWidget {
  const ProjectActionButtonsCard({super.key});

  @override
  Widget build(BuildContext context) {
    Widget actionBtn(String text, IconData icon) {
      return Expanded(
        child: OutlinedButton.icon(
          onPressed: () {},
          icon: Icon(icon, size: 16),
          label: Text(text),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 12),
            side: const BorderSide(color: Color(0xffdceeff)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      );
    }

    return Row(
      children: [
        actionBtn('현장정보 복사', Icons.copy),
        const SizedBox(width: 12),
        actionBtn('일정 복사', Icons.calendar_today),
      ],
    );
  }
}
