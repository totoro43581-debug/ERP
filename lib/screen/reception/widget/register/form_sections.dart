part of '../../reception_register_screen_web.dart';

extension _FormSections on _ReceptionRegisterScreenWebState {
  Widget _form(TextStyle labelStyle) {
    if (widget.contractOnly) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _contractDetailView(labelStyle),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            OutlinedButton(onPressed: _saving ? null : widget.onCancel, child: const Text('수정취소')),
            const SizedBox(width: 8),
            FilledButton(onPressed: _saving ? null : _submit, child: const Text('수정완료')),
          ]),
        ],
      );
    }
    // ✅ 수정1차: 계약/시공중/완료에서는 "접수유형/상담차수" 숨김
    final bool hideMeetingSection =
        _isEdit && (_statusLabel == '계약' || _statusLabel == '시공중' || _statusLabel == '완료');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ✅ 진행상태(수정모드에서만) - 접수유형 위로
        if (_isEdit) ...[
          _row(
            '진행상태',
            labelStyle,
            child: Wrap(
              spacing: 14,
              runSpacing: 10,
              children: _statusLabels.map((label) {
                final selected = _statusLabel == label;
                return InkWell(
                  onTap: () => _updateView(() => _setProgress(label)),
                  borderRadius: BorderRadius.circular(999),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected ? Icons.radio_button_checked : Icons.radio_button_off,
                        size: 18,
                        color: selected ? Colors.black : Colors.black45,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.black : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          _divider(),
        ],

        // ✅ 진행상태 “계약/시공중”일 때만 상세영역 표시
        if (_statusLabel == '계약' || _statusLabel == '시공중' || _statusLabel == '완료') ...[
          _buildDetailByStatus(labelStyle),
          _divider(),
        ],

        // ✅ 수정1차: 접수유형은 계약/시공중/완료에서는 미노출
        if (!hideMeetingSection) ...[
          _row(
            '접수유형',
            labelStyle,
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              children: _receptionSources
                  .map(
                    (e) => _radioChip(
                  groupValue: _receptionSource,
                  value: e,
                  onChanged: (v) => _updateView(() => _receptionSource = v),
                  label: e,
                ),
              )
                  .toList(),
            ),
          ),
          _divider(),
        ],
        ..._consultationRounds(labelStyle),

        ..._staffFields(labelStyle),

        if (_isEdit) ..._contactFields(labelStyle),
        ..._customerAddress(labelStyle),

        ..._datesAndActions(labelStyle),
      ],
    );
  }
}
