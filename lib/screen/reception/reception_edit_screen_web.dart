// lib/screen/reception/reception_edit_screen_web.dart
// ============================================================================
// ReceptionEditScreenWeb (웹 전용 - 수정 화면 래퍼)
// - 상단: 진행상태(칩) 바 노출 (상담수정/접수수정 공통)
// - 하단: 기존 ReceptionRegisterScreenWeb(editingDocId) 재사용
//
// ✅ 수정1차(신규):
// - status를 receptions/{docId}.status 에 저장/업데이트
// - 상단 상태바 클릭 시 즉시 Firestore update + UI 반영
// - 기존 등록폼 코드는 건드리지 않음(최소 분리)
// ============================================================================

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:hoho/screen/reception/reception_register_screen_web.dart';

class ReceptionEditScreenWeb extends StatefulWidget {
  final String docId;
  final VoidCallback onCancel;

  const ReceptionEditScreenWeb({
    super.key,
    required this.docId,
    required this.onCancel,
  });

  @override
  State<ReceptionEditScreenWeb> createState() => _ReceptionEditScreenWebState();
}

class _ReceptionEditScreenWebState extends State<ReceptionEditScreenWeb> {
  bool _loading = true;
  bool _updating = false;

  // receptions.status 값(저장값) / label(표시값) 매핑
  // 필요하면 여기만 수정하면 됩니다.
  final List<_StatusItem> _statuses = const [
    _StatusItem(code: 'new', label: '신규'),
    _StatusItem(code: 'consult', label: '상담중'),
    _StatusItem(code: 'contract', label: '계약중'),
    _StatusItem(code: 'construct', label: '시공중'),
    _StatusItem(code: 'done', label: '완료'),
    _StatusItem(code: 'hold', label: '보류'),
    _StatusItem(code: 'cancel', label: '취소'),
  ];

  String _statusCode = 'new';

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() => _loading = true);
    try {
      final doc =
      await FirebaseFirestore.instance.collection('receptions').doc(widget.docId).get();
      if (!doc.exists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('문서를 찾을 수 없습니다.')));
        widget.onCancel();
        return;
      }

      final data = doc.data() ?? <String, dynamic>{};
      final s = (data['status'] ?? 'new').toString();
      final exists = _statuses.any((e) => e.code == s);

      if (!mounted) return;
      setState(() {
        _statusCode = exists ? s : 'new';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('상태 불러오기 실패: $e')));
    }
  }

  Future<void> _updateStatus(String next) async {
    if (_updating) return;
    if (next == _statusCode) return;

    setState(() => _updating = true);
    try {
      await FirebaseFirestore.instance.collection('receptions').doc(widget.docId).update({
        'status': next,
        'statusUpdatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() {
        _statusCode = next;
        _updating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _updating = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('상태 업데이트 실패: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // ✅ 제일 위: 진행상태 바
        _buildStatusBar(),
        const SizedBox(height: 12),

        // ✅ 아래: 기존 수정 폼(그대로 재사용)
        Expanded(
          child: ReceptionRegisterScreenWeb(
            editingDocId: widget.docId,
            onCancel: widget.onCancel,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5E7EB)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Text(
            '진행상태',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _statuses.map((s) {
                final selected = s.code == _statusCode;
                return InkWell(
                  onTap: _updating ? null : () => _updateStatus(s.code),
                  borderRadius: BorderRadius.circular(999),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? Colors.black : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: selected ? Colors.black : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_updating && selected) ...[
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          s.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusItem {
  final String code;
  final String label;
  const _StatusItem({required this.code, required this.label});
}
