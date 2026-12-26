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
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('일정 조회 실패. 탭을 다시 열어주세요.')));
        return;
      } finally {
        if (mounted) _updateView(() { _savedSchedule = _scheduleList.map((e) => Map<String, dynamic>.from(e)).toList(); _scheduleBusy = false; });
      }
    } else if (mounted) { _updateView(() => _scheduleBusy = false); }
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

  Future<bool> _saveAssignments() async {
    if (_scheduleBusy) return false;
    _scheduleBusy = true;
    final docId = widget.projectData['id'] ?? widget.projectData['docId'] ?? widget.projectData['receptionId'] ?? widget.projectData['documentId'];
    final snapshot = _scheduleList.map((e) => Map<String, dynamic>.from(e)).toList();
    try {
      if (docId == null) throw StateError('Missing project ID');
      await ErpStore.instance.collection('receptions').doc(docId.toString()).update(_sanitizeForJson({
        'scheduleList': snapshot,
        'updatedAt': ErpStore.serverTime,
      }));
      _savedSchedule = snapshot;
      widget.projectData['scheduleList'] = snapshot;
      _ProjectScheduleTabContentState._localScheduleCache[docId.toString()] = snapshot;
      return true;
    } catch (_) {
      _scheduleList.clear();
      _scheduleList.addAll(_savedSchedule.map((e) => Map<String, dynamic>.from(e)));
      widget.projectData['scheduleList'] = _savedSchedule;
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('일정 저장 실패. 이전 일정으로 복구했습니다.')));
      return false;
    } finally {
      _scheduleBusy = false;
      if (mounted) _updateView(() {});
    }
  }
}
