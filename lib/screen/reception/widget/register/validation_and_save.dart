part of '../../reception_register_screen_web.dart';

extension _ValidationAndSave on _ReceptionRegisterScreenWebState {
  void _showError(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('입력 안내'),
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('확인')),
        ],
      ),
    );
  }

  // ===== 검증 =====
  bool get _valid {
    final phoneOk = _phone1.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 9;

    // 수정 시 담당자가 입력되어 있는 경우에만 사용자 존재 여부 확인 (필수 아님)
    if (_isEdit && _managerId != null && _managerId!.trim().isNotEmpty && !_userById.containsKey(_managerId)) return false;

    return (_receptionSource != null) &&
        (_type != null) &&
        phoneOk &&
        (_region != null) &&
        (_branch != null) &&
        _projectNameController.text.trim().isNotEmpty &&
        _address1Controller.text.trim().isNotEmpty &&
        _address2Controller.text.trim().isNotEmpty &&
        _area.text.trim().isNotEmpty &&
        (_emptyStatus != null) &&
        (_consultMethod != null) &&
        (_reservationDate != null) &&
        _memo.text.trim().isNotEmpty &&
        _customerName.text.trim().isNotEmpty &&
        (_siteMainId != null && _siteMainId!.trim().isNotEmpty);
  }

  // ===== 저장 =====
  Future<void> _submit() async {
    final nameOk = _customerName.text.trim().isNotEmpty;
    final phoneOk = _phone1.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 9;
    final projOk = _projectNameController.text.trim().isNotEmpty;
    final addrOk = _address1Controller.text.trim().isNotEmpty;
    final areaOk = _area.text.trim().isNotEmpty;
    final managerOk = _siteMainId != null && _siteMainId!.trim().isNotEmpty;
    final sourceOk = _receptionSource != null;
    final typeOk = _type != null;
    final regionOk = _region != null;
    final branchOk = _branch != null;
    final emptyOk = _emptyStatus != null;
    final methodOk = _consultMethod != null;
    final reserveOk = _reservationDate != null;

    if (!nameOk || !phoneOk || !projOk || !addrOk || !areaOk || !managerOk || !sourceOk || !typeOk || !regionOk || !branchOk || !emptyOk || !methodOk || !reserveOk) {
      List<String> missing = [];
      if (!sourceOk) missing.add('접수경로');
      if (!typeOk) missing.add('유형');
      if (!nameOk) missing.add('고객명');
      if (!phoneOk) missing.add('고객연락처 (최소 9자리 이상)');
      if (!regionOk) missing.add('간편지역');
      if (!branchOk) missing.add('지점');
      if (!projOk) missing.add('프로젝트명');
      if (!addrOk) missing.add('주소');
      if (!areaOk) missing.add('면적');
      if (!emptyOk) missing.add('공실여부');
      if (!methodOk) missing.add('상담방법');
      if (!reserveOk) missing.add('상담예약일');
      if (!managerOk) missing.add('현장 정담당자');

      _showError('필수 입력 항목이 누락되었거나 올바르지 않습니다.\n\n[누락/확인 필요 항목]\n- ${missing.join('\n- ')}');
      return;
    }

    if (!_valid) {
      _showError('입력 내용을 다시 확인해 주세요.');
      return;
    }

    _updateView(() => _saving = true);

    final reservation = DateTime(
      _reservationDate!.year,
      _reservationDate!.month,
      _reservationDate!.day,
      _reservationHour,
      _reservationMinute,
    );

    final map = <String, dynamic>{
      'receptionSource': _receptionSource,
      'type': _type,
      'phone1': _phone1.text,
      'phone2': _phone2.text,
      'region': _region,
      'branch': _branch,
      'project': _projectNameController.text.trim(),
      'address1': _address1Controller.text.trim(),
      'address2': _address2Controller.text.trim(),
      'area': _area.text.trim(),
      'emptyStatus': _emptyStatus,

      // 일정
      'constructStart': _constructRange?.start.toIso8601String(),
      'constructEnd': _constructRange?.end.toIso8601String(),
      'moveInDate': _moveInDate?.toIso8601String(),

      // 상담 예약
      'reservationDateTime': reservation.toIso8601String(),
      'consultMethod': _consultMethod,

      'memo': _memo.text.trim(),
      'firstCounselor': _firstCounselor,
      'customerName': _customerName.text.trim(),
      'contractNo': _contractNoController.text.trim(),

      // 담당자 저장 (id + name 복제 저장)
      'managerId': _managerId,
      'managerName': _userById[_managerId]?.name,
      'siteMainId': _siteMainId,
      'siteMainName': _userById[_siteMainId]?.name,
      'siteSubId': _siteSubId,
      'siteSubName': _userById[_siteSubId]?.name,
      'designerId': _designerId,
      'designerName': _userById[_designerId]?.name,

      // 삭제기능(소프트삭제)
      'isDeleted': false,
      'deletedAt': null,

      // ✅ 상담 대상으로 볼지 여부(실동작 기준)
      'isConsultTarget': _managerId != null && _managerId!.isNotEmpty,

      // ✅ 진행상태 저장
      'status': _statusToCode[_statusLabel] ?? 'new',

      // ✅ 수정4차(계약상세) 저장
      'contractDate': _contractDate?.toIso8601String(),
      'contractEstimate': _contractEstimate,
      'siteFinalEstimatePublic': _siteFinalEstimatePublic,
      'sitePhotoPublic': _sitePhotoPublic,
      'autoCalc': _autoCalc,

      'payTotalSupply': _moneyToInt(_totalSupply),
      'payTotalVat': _moneyToInt(_totalVat),
      'payTotalSum': _moneyToInt(_totalSum),

      'payDepositSupply': _moneyToInt(_depositSupply),
      'payDepositVat': _moneyToInt(_depositVat),
      'payDepositSum': _moneyToInt(_depositSum),
      'payDepositDate': _depositDate?.toIso8601String(),
      'payDepositChecked': _depositChecked,

      'payStartSupply': _moneyToInt(_startSupply),
      'payStartVat': _moneyToInt(_startVat),
      'payStartSum': _moneyToInt(_startSum),
      'payStartDate': _startDate?.toIso8601String(),
      'payStartChecked': _startChecked,

      'payMid1Supply': _moneyToInt(_mid1Supply),
      'payMid1Vat': _moneyToInt(_mid1Vat),
      'payMid1Sum': _moneyToInt(_mid1Sum),
      'payMid1Date': _mid1Date?.toIso8601String(),
      'payMid1Checked': _mid1Checked,

      'payMid2Supply': _moneyToInt(_mid2Supply),
      'payMid2Vat': _moneyToInt(_mid2Vat),
      'payMid2Sum': _moneyToInt(_mid2Sum),
      'payMid2Date': _mid2Date?.toIso8601String(),
      'payMid2Checked': _mid2Checked,

      'payFinalSupply': _moneyToInt(_finalSupply),
      'payFinalVat': _moneyToInt(_finalVat),
      'payFinalSum': _moneyToInt(_finalSum),
      'payFinalDate': _finalDate?.toIso8601String(),
      'payFinalChecked': _finalChecked,

      // (수정폼 전용) 상담 차수
      if (_isEdit) 'consultRounds': _rounds.map((r) => r.toMap()).toList(),
    };

    try {
      if (_isEdit) {
        await ErpStore.instance.collection('receptions').doc(widget.editingDocId!).update({
          ...map,
          'updatedAt': ErpStore.serverTime,
        });

        if (widget.onSubmit != null) {
          await Future.sync(() => widget.onSubmit!({...map, 'id': widget.editingDocId}));
        }
      } else {
        final docRef = await ErpStore.instance.collection('receptions').add({
          ...map,
          'createdAtTs': ErpStore.serverTime,
          'createdAt': ErpStore.serverTime,
          'createdAtIso': DateTime.now().toIso8601String(),
        });

        await docRef.update({'id': docRef.id});
        if (widget.onSubmit != null) {
          await Future.sync(() => widget.onSubmit!({...map, 'id': docRef.id}));
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? '수정 완료' : '접수등록 완료')),
      );
      widget.onCancel();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('저장 실패: $e')));
      _updateView(() => _saving = false);
    }
  }
}
