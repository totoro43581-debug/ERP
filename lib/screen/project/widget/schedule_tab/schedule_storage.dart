part of '../project_schedule_tab.dart';

extension _ScheduleStorage on _ProjectScheduleTabContentState {
  Future<void> _loadSchedule() async {
    final docId = widget.projectData['id'] ?? widget.projectData['docId'] ?? widget.projectData['receptionId'] ?? widget.projectData['documentId'];
    if (docId != null) {
      try {
        final doc = await ErpStore.instance.collection('receptions').doc(docId.toString()).get();
        if (doc.exists && doc.data()?['scheduleList'] is List) {
          final list = doc.data()?['scheduleList'] as List;
          {
            if (!mounted) return;
            _updateView(() {
              _scheduleList.clear();
              _scheduleList.addAll(list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
              widget.projectData['scheduleList'] = _scheduleList;
              _ProjectScheduleTabContentState._localScheduleCache[docId.toString()] = List.from(_scheduleList.map((e) => Map<String, dynamic>.from(e)));
            });
            return;
          }
        }
      } catch (_) {}
    }
  }

  Map<String, dynamic> _sanitizeForJson(Map<String, dynamic> data) {
    final Map<String, dynamic> result = {};
    data.forEach((key, value) {
      if (value is DateTime) {
        result[key] = value.toIso8601String();
      } else if (value is Map) {
        result[key] = _sanitizeForJson(Map<String, dynamic>.from(value));
      } else if (value is List) {
        result[key] = value.map((e) {
          if (e is DateTime) return e.toIso8601String();
          if (e is Map) return _sanitizeForJson(Map<String, dynamic>.from(e));
          return e;
        }).toList();
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  Future<void> _saveAssignments() async {
    widget.projectData['scheduleList'] = _scheduleList;
    final docId = widget.projectData['id'] ?? widget.projectData['docId'] ?? widget.projectData['receptionId'] ?? widget.projectData['documentId'];
    if (docId != null) {
      // Save to local static cache immediately
      _ProjectScheduleTabContentState._localScheduleCache[docId.toString()] = List.from(_scheduleList.map((e) => Map<String, dynamic>.from(e)));

      try {
        final docRef = ErpStore.instance.collection('receptions').doc(docId.toString());
        await docRef.update(_sanitizeForJson({
          'scheduleList': _scheduleList,
          'updatedAt': ErpStore.serverTime,
        }));
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('일정 저장 실패. 서버 연결을 확인한 후 다시 시도하세요.')),
          );
        }
      }
    }
  }
}
