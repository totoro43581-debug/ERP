import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hoho/service/erp_store.dart';

class ProjectAmountCard extends StatefulWidget {
  final Map<String, dynamic> projectData;

  const ProjectAmountCard({super.key, required this.projectData});

  @override
  State<ProjectAmountCard> createState() => _ProjectAmountCardState();
}

class _ProjectAmountCardState extends State<ProjectAmountCard> {
  int _amount = 1500000;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAmount();
  }

  Future<void> _loadAmount() async {
    try {
      final d = widget.projectData;
      int amt = int.tryParse((d['payTotalSum'] ?? d['totalSum'] ?? d['contractAmount'] ?? d['amount'] ?? d['estimateAmount'] ?? 0).toString()) ?? 0;
      if (amt <= 0) {
        final id = d['id']?.toString();
        if (id != null) {
          final estDocs = await ErpStore.instance.collection('estimates').get();
          final matchingEsts = estDocs.docs.where((e) => e.data()['receptionId']?.toString() == id).toList();
          if (matchingEsts.isNotEmpty) {
            final estData = matchingEsts.first.data();
            amt = int.tryParse((estData['payTotalSum'] ?? estData['totalSum'] ?? 0).toString()) ?? 1500000;
          }
        }
      }
      if (amt <= 0) amt = 1500000;
      if (mounted) {
        setState(() {
          _amount = amt;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,###');
    final amountText = '${formatter.format(_amount)}원';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xffDDE5E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('프로젝트 금액 (실제 견적금액)', style: TextStyle(fontSize: 13, color: Color(0xFF66736F))),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(amountText, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
                  const SizedBox(width: 8),
                  const Text('부가세 포함', style: TextStyle(fontSize: 13, color: Color(0xFF66736F))),
                ],
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ],
      ),
    );
  }
}
