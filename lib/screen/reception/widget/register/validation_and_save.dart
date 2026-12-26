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

  Future<void> _submit() async {
    if (_saving) return;
    final issues = [
      if (_customerName.text.trim().isEmpty) '고객명을 입력하세요.',
      if (digits(_phone1.text).length < 9) '고객연락처는 숫자 9자리 이상으로 입력하세요.',
      if (!_isEdit && _memo.text.replaceAll(RegExp(r'(공실여부|공실일정|시공일정|입주일정|시공예산):|\s'), '').isEmpty)
        '상담요청에 문의 내용을 입력하세요.',
      if ((_statusLabel == '상담') && (_managerId ?? '').isEmpty)
        '상담 전환 시 상담/계약담당자를 지정하세요.',
      if (['보류', '취소'].contains(_statusLabel) && _statusReason.trim().isEmpty) '${_statusLabel} 사유를 입력하세요.',
      if (_contact == '상담예약' && _reservationDate == null) '상담 예약일을 선택하세요.',
      if (_contact == '재연락예정' && _callback == null) '재연락 일시를 선택하세요.',
    ];
    if (issues.isNotEmpty) {
      _showError(issues.join('\n'));
      return;
    }
    _updateView(() => _saving = true);
    try {
      if (!await _checkExisting()) {
        _updateView(() => _saving = false);
        return;
      }
    } catch (_) {
      _updateView(() => _saving = false);
      if (mounted) _showError('기존 접수 조회 실패. 연결을 확인하고 다시 시도하세요.');
      return;
    }
    if (!mounted) return;
    final reservation = _reservationDate == null
        ? null
        : DateTime(
            _reservationDate!.year,
            _reservationDate!.month,
            _reservationDate!.day,
            _reservationHour,
            _reservationMinute,
          );

    // Warn about another active booking for the same manager and time.
    if (reservation != null && (_managerId ?? '').isNotEmpty) {
      try {
        final records = await ErpStore.instance.collection('receptions').get();
        final conflicts = records.docs.where((doc) {
          final d = doc.data();
          if (doc.id == widget.editingDocId || !customerRecord(d) ||
              d['managerId'] != _managerId ||
              ['cancel', 'hold', 'done', 'contract', 'construct'].contains(d['status']) ||
              ['취소', '보류'].contains(contactOf(d))) return false;
          final date = DateTime.tryParse('${d['reservationDateTime'] ?? ''}');
          return date != null && date.difference(reservation).inMinutes.abs() < 1;
        }).toList();
        if (!mounted) return;
        if (conflicts.isNotEmpty) {
          final proceed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('상담 일정 중복 안내'),
              content: Text('같은 담당자의 동일 시간 상담예약이 있습니다.\n${conflicts.map((d) => d.data()['customerName'] ?? '').join(', ')}\n그래도 저장하시겠습니까?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('일정 수정')),
                TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('저장')),
              ],
            ),
          );
          if (!mounted) return;
          if (proceed != true) {
            _updateView(() => _saving = false);
            return;
          }
        }
      } catch (_) {
        if (!mounted) return;
        _updateView(() => _saving = false);
        _showError('상담 일정 조회에 실패했습니다. 다시 시도하세요.');
        return;
      }
    }

    final map = <String, dynamic>{
      ..._contactData,
      'receptionSource': _receptionSource,
      'type': _type,
      'phone1': _phone1.text,
      'phone2': _phone2.text,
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
      'reservationDateTime': reservation?.toIso8601String(),
      'consultMethod': _consultMethod,

      'memo': _memo.text.trim(),
      'firstCounselor': _firstCounselor,
      'customerName': _customerName.text.trim(),
      'contractNo': _contractNoController.text.trim(),

      // 담당자 저장 (id + name 복제 저장)
      'managerId': _managerId,
      'managerName': _userById[_managerId]?.name ??
          (_managerId != null && _managerId == _original['managerId'] ? _original['managerName'] : null),
      'siteMainId': _siteMainId,
      'siteMainName': _userById[_siteMainId]?.name ??
          (_siteMainId != null && _siteMainId == _original['siteMainId'] ? _original['siteMainName'] : null),
      'siteSubId': _siteSubId,
      'siteSubName': _userById[_siteSubId]?.name ??
          (_siteSubId != null && _siteSubId == _original['siteSubId'] ? _original['siteSubName'] : null),
      'designerId': _designerId,
      'designerName': _userById[_designerId]?.name ??
          (_designerId != null && _designerId == _original['designerId'] ? _original['designerName'] : null),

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

    if (widget.contractOnly || ['계약', '시공중', '완료'].contains(_statusLabel)) {
      final errors = <String>[];
      const stages = {'Deposit':'계약금','Start':'시작금','Mid1':'중도금1차','Mid2':'중도금2차','Final':'막대금'};
      for (final entry in {...stages, 'Total':'최초 결제금액'}.entries) {
        final prefix = 'pay${entry.key}';
        if (map['${prefix}Supply'] + map['${prefix}Vat'] != map['${prefix}Sum']) {
          errors.add('${entry.value}: 공급가액과 부가세의 합이 합계와 일치하지 않습니다.');
        }
      }
      for (final suffix in ['Supply','Vat','Sum']) {
        final total = stages.keys.fold<int>(0, (sum, stage) => sum + (map['pay$stage$suffix'] as int));
        if (total != map['payTotal$suffix']) {
          errors.add('최초 결제금액과 분할 납부금액의 합계가 일치하지 않습니다.');
          break;
        }
      }
      if (_isEdit) {
        for (final entry in stages.entries) {
          final prefix = 'pay${entry.key}';
          if (_original['${prefix}Checked'] == true && map['${prefix}Checked'] == true) {
            for (final suffix in ['Supply','Vat','Sum']) {
              final old = num.tryParse((_original['$prefix$suffix'] ?? 0).toString().replaceAll(',', ''));
              if (old != map['$prefix$suffix']) {
                errors.add('${entry.value}: 입금 확인된 금액은 확인 해제 후 수정하세요.');
                break;
              }
            }
          }
        }
      }
      if (errors.isNotEmpty) {
        _updateView(() => _saving = false);
        _showError(errors.join('\n'));
        return;
      }
    }

    try {
      final contractNo = _contractNoController.text.trim().toLowerCase();
      if (!widget.contractOnly && contractNo.isNotEmpty &&
          (!_isEdit || contractNo != (_original['contractNo'] ?? '').toString().trim().toLowerCase())) {
        final records = await ErpStore.instance.collection('receptions').get();
        if (!mounted) return;
        if (records.docs.any((doc) => doc.id != widget.editingDocId &&
            (doc.data()['contractNo'] ?? '').toString().trim().toLowerCase() == contractNo)) {
          _updateView(() => _saving = false);
          _showError('이미 사용 중인 계약번호입니다. 다른 계약번호를 입력하세요.');
          return;
        }
      }
      final selected = map['contractEstimate']?.toString();
      if (selected != null && selected.isNotEmpty &&
          (selected != _original['contractEstimate']?.toString() || _original['contractEstimateSnapshot'] == null)) {
        final estimate = await ErpStore.instance.collection('estimates').doc(selected).get();
        if (!mounted) return;
        final data = estimate.data();
        if (!estimate.exists || data == null || data['isDeleted'] == true) {
          _updateView(() => _saving = false);
          _showError('선택한 계약 견적서를 확인할 수 없습니다. 견적서를 다시 선택하세요.');
          return;
        }
        map['contractEstimateSnapshot'] = {
          'estimateId': selected,
          'estimateTotal': data['estimateTotal'],
          'contractTotal': map['payTotalSum'],
          'capturedAt': DateTime.now().toUtc().toIso8601String(),
          'capturedBy': Supabase.instance.client.auth.currentUser?.id,
          'estimate': data,
        };
      }
      if (_isEdit) {
        if (widget.contractOnly) {
          final patch = Map<String, dynamic>.fromEntries(map.entries.where((e) => e.key.startsWith('pay') || ['contractDate', 'contractEstimate', 'contractEstimateSnapshot', 'siteFinalEstimatePublic', 'sitePhotoPublic', 'autoCalc'].contains(e.key)));
          await _saveEdit(patch);
          if (mounted) widget.onSubmit?.call(patch);
          if (mounted) widget.onCancel();
          return;
        }
        await _saveEdit(map);
        if (widget.onSubmit != null) {
          await Future.sync(() => widget.onSubmit!({..._original, ...map, 'id': widget.editingDocId}));
        }
      } else {
        final docRef = await ErpStore.instance.collection('receptions').add({
          ...map,
          'createdAtTs': ErpStore.serverTime,
          'createdAt': ErpStore.serverTime,
          'createdAtIso': DateTime.now().toIso8601String(),
        });

        _clearDraft();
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
      _updateView(() => _saving = false);
      if (e.toString().contains('hoho_contract_no_unique')) {
        _showError('이미 사용 중인 계약번호입니다. 다른 계약번호를 입력하세요.');
        return;
      }
      if (e.toString().contains('RECEPTION_CONFLICT')) {
        _showError('다른 직원이 접수 정보를 수정했거나 삭제했습니다. 저장을 중단했습니다. 현재 입력 내용을 확인한 뒤 수정 화면을 다시 열어 최신 정보를 확인하세요.');
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('저장 실패: $e')));
    }
  }
}
