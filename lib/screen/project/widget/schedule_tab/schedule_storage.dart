part of '../project_schedule_tab.dart';

extension _ScheduleStorage on _ProjectScheduleTabContentState {
  Future<void> _loadSchedule() async {
    final docId = widget.projectData['id'] ?? widget.projectData['docId'] ?? widget.projectData['receptionId'] ?? widget.projectData['documentId'];
    if (docId != null) {
      try {
        final doc = await ErpStore.instance.collection('receptions').doc(docId.toString()).get();
        if (doc.exists && doc.data()?['scheduleList'] is List) {
          final list = doc.data()?['scheduleList'] as List;
          if (list.isNotEmpty) {
            if (!mounted) return;
            _updateView(() {
              _scheduleList.clear();
              _scheduleList.addAll(list.map((e) => Map<String, dynamic>.from(e)));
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
        final currentDoc = await docRef.get();
        final Map<String, dynamic> currentData = currentDoc.exists && currentDoc.data() != null
            ? Map<String, dynamic>.from(currentDoc.data()!)
            : {};

        final Map<String, dynamic> fullData = {
          ...currentData,
          ...widget.projectData.map((k, v) => MapEntry(k.toString(), v)),
          'scheduleList': _scheduleList,
          'updatedAt': ErpStore.serverTime,
        };

        final sanitized = _sanitizeForJson(fullData);
        await docRef.update(sanitized);
      } catch (e) {
        try {
          final docRef = ErpStore.instance.collection('receptions').doc(docId.toString());
          await docRef.update({
            'scheduleList': _scheduleList,
          });
        } catch (_) {}
      }
    }
  }
}
