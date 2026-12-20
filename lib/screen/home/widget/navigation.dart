part of '../home_screen_web.dart';

extension _Navigation on _HomeScreenWebState {
  bool get _editing => _popupIndex == 98 && _userSubScreen == 'edit' ||
      _selectedIndex == 0 && {'register','edit'}.contains(_receptionSubScreen) ||
      _selectedIndex == 1 && _consultationSubScreen == 'edit' ||
      _selectedIndex == 2 && _estimateSubScreen != 'list';

  Future<bool> _confirmReceptionExit() async {
    if (_selectedIndex != 0 ||
        !{'register', 'edit'}.contains(_receptionSubScreen)) return true;
    final registering = _receptionSubScreen == 'register';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('접수 화면 이동 확인'),
        content: Text(registering
            ? '작성 내용은 현재 탭에 임시저장됩니다. 이동하시겠습니까?'
            : '저장하지 않은 수정 내용이 사라질 수 있습니다. 이동하시겠습니까?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('계속 작성')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('이동')),
        ],
      ),
    );
    return confirmed == true && mounted;
  }

  void _back() async {
    if (!await _confirmReceptionExit() || !mounted) return;
    _updateView(() {
      if (_popupIndex != null) {
        if (_popupIndex == 98 && _userSubScreen == 'edit') {
          _userSubScreen = 'list';
          _selectedUserId = null;
        } else {
          _popupIndex = null;
          _selectedIndex = _beforePopup;
        }
      } else if (_selectedIndex == 0 && _receptionSubScreen != 'list') {
        if (_editFromSchedule) {
          _editFromSchedule = false;
          _selectedIndex = 4;
          _receptionSubScreen = 'list';
        } else if (_receptionSubScreen == 'timeline' ||
            (_receptionSubScreen == 'edit' && _selectedReceptionData != null)) {
          _receptionSubScreen = 'detail';
        } else {
          _receptionSubScreen = 'list';
          _selectedReceptionId = null;
          _selectedReceptionData = null;
        }
      } else if (_selectedIndex == 1 && _consultationSubScreen != 'list') {
        _consultationSubScreen = _consultationSubScreen == 'edit' && _selectedConsultationData != null
            ? 'detail' : 'list';
        if (_consultationSubScreen == 'list') {
          _selectedConsultationData = null;
          _selectedConsultationId = null;
        }
      } else if (_selectedIndex == 2 && _estimateSubScreen != 'list') {
        if (_estimateSubScreen == 'fromConsultation') _selectedIndex = 1;
        _estimateSubScreen = 'list';
        _selectedEstimateId = null;
      } else if (_selectedIndex == 4 && _scheduleSubScreen == 'detail') {
        _scheduleSubScreen = 'calendar';
        _selectedScheduleReceptionData = null;
      } else if (_previousMenus.isNotEmpty) {
        _onMenuTap(_previousMenus.removeLast(), remember: false);
      }
    });
    _saveWorkingState();
  }

  void _onMenuTap(int index, {bool remember = true}) async {
    if (!await _confirmReceptionExit() || !mounted) return;
    if (remember && _selectedIndex >= 0 && _selectedIndex != index) {
      _previousMenus.add(_selectedIndex);
      if (_previousMenus.length > 64) _previousMenus.removeAt(0);
    }
    _editFromSchedule = false;
    _updateView(() {
      _selectedIndex = index;
      _isCustomerDashboard = false;
      _popupIndex = null;

      if (index == 0) {
        _receptionSubScreen = 'list';
        _selectedReceptionId = null;
        _selectedReceptionData = null;
      } else if (index == 1) {
        _consultationSubScreen = 'list';
        _selectedConsultationId = null;
        _selectedConsultationData = null;
      } else if (index == 2) {
        _estimateSubScreen = 'list';
        _selectedEstimateId = null;
      } else if (index == 4) {
        _scheduleSubScreen = 'calendar';
        _selectedScheduleReceptionData = null;
      } else if (index == 3) {
        _projectSubScreen = 'list';
        _selectedProjectId = null;
        _selectedProjectData = null;
      } else if (index == 7) {
        _managementResetKey++;
        _managementSubScreen = 'dashboard';
      }
    });
    _saveWorkingState();
  }

  void _onPopupTap(int index) async {
    if (!await _confirmReceptionExit() || !mounted) return;
    _updateView(() {
      if (_selectedIndex >= 0) _beforePopup = _selectedIndex;
      _popupIndex = index;
      _selectedIndex = -1;
    });
    _saveWorkingState();
  }

  Future<void> _openScheduleReceptionDetail(String receptionId) async {
    try {
      final doc = await ErpStore.instance.collection('receptions').doc(receptionId).get();
      if (!doc.exists) return;
      final data = doc.data()!;
      data['id'] = receptionId;

      if (!mounted) return;
      _updateView(() {
        _selectedScheduleReceptionData = data;
        _scheduleSubScreen = 'detail';
      });
    } catch (_) {}
  }

  Future<void> _runHolidaySync() async {
    final now = DateTime.now();
    final years = [now.year, now.year + 1];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('공휴일 동기화'),
        content: Text('${years[0]}년 + ${years[1]}년 공휴일을 Supabase(holidays)에 저장합니다.\n\n진행하시겠습니까?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('진행')),
        ],
      ),
    );
    if (ok != true) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AlertDialog(
        content: SizedBox(
          height: 70,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('동기화 중...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      int totalInserted = 0;
      for (final y in years) {
        final inserted = await HolidaySyncService.syncYear(y);
        totalInserted += inserted;
      }

      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('완료: ${years[0]}년+${years[1]}년 공휴일 $totalInserted건 저장됨')),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('동기화 실패: $e')),
        );
      }
    }
  }
}
