import 'package:flutter/material.dart';
import 'dart:html' as html;
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:hoho/service/erp_store.dart';

part 'consultation_tab/record_actions.dart';
part 'consultation_tab/record_dialogs.dart';
part 'consultation_tab/consultation_input.dart';
part 'consultation_tab/consultation_history.dart';

class ProjectConsultationTabContent extends StatefulWidget {
  final Map<String, dynamic> projectData;

  const ProjectConsultationTabContent({
    super.key,
    required this.projectData,
  });

  @override
  State<ProjectConsultationTabContent> createState() => _ProjectConsultationTabContentState();
}

class _ProjectConsultationTabContentState extends State<ProjectConsultationTabContent> {
  // 분리된 위젯 메서드도 원래 State의 갱신 주기를 사용합니다.
  void _updateView(VoidCallback change) => setState(change);

  final TextEditingController _contentController = TextEditingController();
  String _type = '통화';
  DateTime _selectedDate = DateTime.now();
  final List<Map<String, dynamic>> _records = [];
  final List<Map<String, dynamic>> _unresolvedItems = [];
  String? _attachedImageUrl;
  bool _saving = false;
  String? _actorUid;
  String? _actorName;
  Future<void> _loadActor() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final snap = await ErpStore.instance.collection('users').doc(uid).get();
      final data = snap.data();
      if (!mounted || data == null || Supabase.instance.client.auth.currentUser?.id != uid) return;
      final name = (data['displayName'] ?? data['name'] ?? '').toString().trim();
      if (name.isEmpty) return;
      _updateView(() { _actorUid = uid; _actorName = name; });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('로그인 직원 정보를 확인할 수 없습니다. 상담 탭을 다시 열어주세요.')));
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadActor();
    final existingRecords = widget.projectData['consultationRecords'] ?? widget.projectData['consultations'];
    if (existingRecords is List) {
      _records.addAll(existingRecords.whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
    }

    final existingUnresolved = widget.projectData['unresolvedItems'];
    if (existingUnresolved is List) {
      _unresolvedItems.addAll(existingUnresolved.whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Custom HOHO ERP Style Header Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFDDE5E3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF285B51),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: const Text('C', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  const SizedBox(width: 10),
                  const Text('상담 기록 관리', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                ],
              ),
              const Text('통화 및 현장 미팅 내용을 기록하고 체계적으로 관리하세요.', style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
        const SizedBox(height: 16),

        ..._consultationInput(context),

        ..._consultationHistory(context),
      ],
    );
  }
}
