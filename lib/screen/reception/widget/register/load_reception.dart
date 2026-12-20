part of '../../reception_register_screen_web.dart';

extension _LoadReception on _ReceptionRegisterScreenWebState {
  Future<void> _loadEditDocument() async {
    _updateView(() => _loadingEdit = true);
    try {
      final snap =
      await ErpStore.instance.collection('receptions').doc(widget.editingDocId!).get();

      if (!snap.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('문서를 찾을 수 없습니다.')),
          );
          widget.onCancel();
        }
        return;
      }

      final d = snap.data()!; if(!mounted)return; _original=d; _restoreContact(d); _contact=contactOf(d);

      // ✅ 진행상태 로드
      final code = (d['status'] ?? 'new').toString();
      _statusLabel = _codeToStatus[code] ?? '접수';

      // ===== 텍스트/선택 값 =====
      _receptionSource = d['receptionSource'];
      _type = d['type'];
      _phone1.text = (d['phone1'] ?? '').toString();
      _phone2.text = (d['phone2'] ?? '').toString();
      _project.text = (d['project'] ?? '').toString();
      _addr1.text = (d['address1'] ?? '').toString();
      _addr2.text = (d['address2'] ?? '').toString();
      _area.text = (d['area'] ?? '').toString();
      _emptyStatus = d['emptyStatus'];
      _consultMethod = d['consultMethod'];
      _memo.text = (d['memo'] ?? '').toString();
      _customerName.text = (d['customerName'] ?? '').toString();
      _contractNoController.text = (d['contractNo'] ?? '').toString();

      DateTime? parseIso(dynamic v) {
        if (v == null) return null;
        try {
          return DateTime.parse(v.toString());
        } catch (_) {
          return null;
        }
      }

      // ===== 일정 =====
      final cs = parseIso(d['constructStart']);
      final ce = parseIso(d['constructEnd']);
      if (cs != null && ce != null) {
        _constructRange = DateTimeRange(
          start: DateTime(cs.year, cs.month, cs.day),
          end: DateTime(ce.year, ce.month, ce.day),
        );
      }

      final md = parseIso(d['moveInDate']);
      if (md != null) {
        _moveInDate = DateTime(md.year, md.month, md.day);
      }

      final rdt = parseIso(d['reservationDateTime']);
      if (rdt != null) {
        _reservationDate = DateTime(rdt.year, rdt.month, rdt.day);
        _reservationHour = rdt.hour;
        _reservationMinute = rdt.minute;
      }

      _statusReason = (d['statusReason'] ?? '').toString();
      if (_contact == '연락대기') _contact = '신규접수';
      _setProgress(_statusLabel);

      // ===== 담당자 id =====
      _managerId = d['managerId']?.toString();
      _siteMainId = d['siteMainId']?.toString();
      _siteSubId = d['siteSubId']?.toString();
      _designerId = d['designerId']?.toString();

      // ✅ 수정4차(계약상세) 로드
      DateTime? parseIso2(dynamic v) {
        if (v == null) return null;
        try { return DateTime.parse(v.toString()); } catch (_) { return null; }
      }

      _contractDate = parseIso2(d['contractDate']);
      _contractEstimate = d['contractEstimate']?.toString();

      _siteFinalEstimatePublic = (d['siteFinalEstimatePublic'] ?? '불가능').toString();
      _sitePhotoPublic = (d['sitePhotoPublic'] ?? '불가능').toString();
      _autoCalc = (d['autoCalc'] ?? true) == true;

      _setMoney(_totalSupply, (d['payTotalSupply'] ?? 0) as int);
      _setMoney(_totalVat, (d['payTotalVat'] ?? 0) as int);
      _setMoney(_totalSum, (d['payTotalSum'] ?? 0) as int);

      _setMoney(_depositSupply, (d['payDepositSupply'] ?? 0) as int);
      _setMoney(_depositVat, (d['payDepositVat'] ?? 0) as int);
      _setMoney(_depositSum, (d['payDepositSum'] ?? 0) as int);
      _depositDate = parseIso2(d['payDepositDate']);
      _depositChecked = (d['payDepositChecked'] ?? false) == true;

      _setMoney(_startSupply, (d['payStartSupply'] ?? 0) as int);
      _setMoney(_startVat, (d['payStartVat'] ?? 0) as int);
      _setMoney(_startSum, (d['payStartSum'] ?? 0) as int);
      _startDate = parseIso2(d['payStartDate']);
      _startChecked = (d['payStartChecked'] ?? false) == true;

      _setMoney(_mid1Supply, (d['payMid1Supply'] ?? 0) as int);
      _setMoney(_mid1Vat, (d['payMid1Vat'] ?? 0) as int);
      _setMoney(_mid1Sum, (d['payMid1Sum'] ?? 0) as int);
      _mid1Date = parseIso2(d['payMid1Date']);
      _mid1Checked = (d['payMid1Checked'] ?? false) == true;

      _setMoney(_mid2Supply, (d['payMid2Supply'] ?? 0) as int);
      _setMoney(_mid2Vat, (d['payMid2Vat'] ?? 0) as int);
      _setMoney(_mid2Sum, (d['payMid2Sum'] ?? 0) as int);
      _mid2Date = parseIso2(d['payMid2Date']);
      _mid2Checked = (d['payMid2Checked'] ?? false) == true;

      _setMoney(_finalSupply, (d['payFinalSupply'] ?? 0) as int);
      _setMoney(_finalVat, (d['payFinalVat'] ?? 0) as int);
      _setMoney(_finalSum, (d['payFinalSum'] ?? 0) as int);
      _finalDate = parseIso2(d['payFinalDate']);
      _finalChecked = (d['payFinalChecked'] ?? false) == true;

      // 자동계산 켜져 있으면 한번 정합
      if (_autoCalc) {
        _recalcAll();
      }


      // ===== 상담 차수 =====
      _rounds.clear();
      _roundKeys.clear();
      if (d['consultRounds'] is List) {
        for (final item in (d['consultRounds'] as List)) {
          final r = _ConsultRound.fromMap(item);
          if (r != null) {
            _rounds.add(r);
            _roundKeys.add(GlobalKey());
          }
        }
      }

      if (mounted) _updateView(() => _loadingEdit = false);
    } catch (e) {
      if (!mounted) return;
      _updateView(() => _loadingEdit = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('불러오기 실패: $e')));
      widget.onCancel();
    }
  }
}
