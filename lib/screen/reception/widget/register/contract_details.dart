part of '../../reception_register_screen_web.dart';

extension _ContractDetails on _ReceptionRegisterScreenWebState {
  // ===============================
  // ✅ 진행상태별 상세 UI 분기 (State 클래스 안쪽)
  // ===============================
  Widget _buildDetailByStatus(TextStyle labelStyle) {
    if (_statusLabel == '계약') {
      return _contractDetailView(labelStyle);
    }
    if (_statusLabel == '시공중') {
      return _constructDetailView(labelStyle);
    }
    if (_statusLabel == '완료') {
      return _doneDetailView(labelStyle);
    }
    return const SizedBox.shrink();
  }

  // ===================================================================
  // ✅ 수정4차(계약상세) UI
  // ===================================================================
  Widget _contractDetailView(TextStyle labelStyle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('계약 상세', style: widget.contractOnly ? labelStyle.copyWith(fontSize: 16, fontWeight: FontWeight.w600) : labelStyle),
        const SizedBox(height: 12),

        // 계약일자
        _row(
          '계약일자',
          labelStyle,
          child: _dateFieldAnchor(
            anchorKey: _keyContractDate,
            text: _contractDate == null ? '' : DateFormat('yyyy-MM-dd').format(_contractDate!),
            hint: '계약일자',
            onTap: () => _openSingleDatePicker(
              anchorKey: _keyContractDate,
              initial: _contractDate,
              onPicked: (d) => _updateView(() => _contractDate = d),
            ),
          ),
        ),
        _divider(),

        // 계약 견적서
        _row(
          '계약 견적서',
          labelStyle,
          child: DropdownButtonFormField<String>(
            key: ValueKey(_estimateOptions.any((e) => e.id == _contractEstimate) ? _contractEstimate : null),
            initialValue: _estimateOptions.any((e) => e.id == _contractEstimate) ? _contractEstimate : null,
            isExpanded: true,
            style: widget.contractOnly ? const TextStyle(fontFamily: 'Pretendard', fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFF202826)) : null,
            decoration: widget.contractOnly ? _decoration() : const InputDecoration(
              isDense: true,
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('선택해 주세요')),
              for (final est in _estimateOptions)
                DropdownMenuItem(value: est.id, child: Text(est.title, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) {
              _updateView(() {
                _contractEstimate = v;
                _applyEstimateById(v);
              });
            },
          ),
        ),
        _divider(),

        // 사이트 최종견적서 공개여부
        _row(
          '사이트 최종견적서 공개여부',
          labelStyle,
          child: _twoRadio(
            left: '공개가능',
            right: '불가능',
            value: _siteFinalEstimatePublic,
            onChanged: (v) => _updateView(() => _siteFinalEstimatePublic = v),
          ),
        ),
        _divider(),

        // 사이트 사진 공개여부
        _row(
          '사이트 사진 공개여부',
          labelStyle,
          child: _twoRadio(
            left: '공개가능',
            right: '불가능',
            value: _sitePhotoPublic,
            onChanged: (v) => _updateView(() => _sitePhotoPublic = v),
          ),
        ),
        _divider(),

        // 자동계산
        _row(
          '자동계산',
          labelStyle,
          child: Row(
            children: [
              Checkbox(
                value: _autoCalc,
                onChanged: (v) => _updateView(() {
                  _autoCalc = v ?? true;
                  _recalcAll();
                }),
              ),
              const Text('자동계산'),
            ],
          ),
        ),
        _divider(),

        if (widget.contractOnly) _row('결제 계획', labelStyle.copyWith(fontWeight: FontWeight.w600), child: _paymentColumnHeader()),
        // 최초 결제금액(총액)
        _row(
          '최초 결제금액',
          labelStyle,
          child: _money3(
            supply: _totalSupply,
            vat: _totalVat,
            sum: _totalSum,
            onChanged: () {
              if (_autoCalc) _distributeTotal();
            },
          ),
        ),
        _divider(),

        // 계약금
        _row(
          '계약금',
          labelStyle,
          child: _payRow(
            supply: _depositSupply,
            vat: _depositVat,
            sum: _depositSum,
            dateKey: _keyDepositDate,
            date: _depositDate,
            onPickDate: (d) => _updateView(() => _depositDate = d),
            checked: _depositChecked,
            onChecked: (v) => _updateView(() => _depositChecked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_depositSupply, _depositVat, _depositSum);
              _recalcTotalFromParts();
            },
          ),
        ),
        _divider(),

        // 시작금
        _row(
          '시작금',
          labelStyle,
          child: _payRow(
            supply: _startSupply,
            vat: _startVat,
            sum: _startSum,
            dateKey: _keyStartDate,
            date: _startDate,
            onPickDate: (d) => _updateView(() => _startDate = d),
            checked: _startChecked,
            onChecked: (v) => _updateView(() => _startChecked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_startSupply, _startVat, _startSum);
              _recalcTotalFromParts();
            },
          ),
        ),
        _divider(),

        // 중도금1차
        _row(
          '중도금1차',
          labelStyle,
          child: _payRow(
            supply: _mid1Supply,
            vat: _mid1Vat,
            sum: _mid1Sum,
            dateKey: _keyMid1Date,
            date: _mid1Date,
            onPickDate: (d) => _updateView(() => _mid1Date = d),
            checked: _mid1Checked,
            onChecked: (v) => _updateView(() => _mid1Checked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_mid1Supply, _mid1Vat, _mid1Sum);
              _recalcTotalFromParts();
            },
          ),
        ),
        _divider(),

        // 중도금2차
        _row(
          '중도금2차',
          labelStyle,
          child: _payRow(
            supply: _mid2Supply,
            vat: _mid2Vat,
            sum: _mid2Sum,
            dateKey: _keyMid2Date,
            date: _mid2Date,
            onPickDate: (d) => _updateView(() => _mid2Date = d),
            checked: _mid2Checked,
            onChecked: (v) => _updateView(() => _mid2Checked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_mid2Supply, _mid2Vat, _mid2Sum);
              _recalcTotalFromParts();
            },
          ),
        ),
        _divider(),

        // 막대금
        _row(
          '막대금',
          labelStyle,
          child: _payRow(
            supply: _finalSupply,
            vat: _finalVat,
            sum: _finalSum,
            dateKey: _keyFinalDate,
            date: _finalDate,
            onPickDate: (d) => _updateView(() => _finalDate = d),
            checked: _finalChecked,
            onChecked: (v) => _updateView(() => _finalChecked = v),
            onChanged: () {
              if (_autoCalc) _recalcRow(_finalSupply, _finalVat, _finalSum);
              _recalcTotalFromParts();
            },
          ),
        ),
      ],
    );
  }
}
