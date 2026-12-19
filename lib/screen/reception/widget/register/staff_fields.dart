part of '../../reception_register_screen_web.dart';

extension _StaffFields on _ReceptionRegisterScreenWebState {
  List<Widget> _staffFields(TextStyle labelStyle) => [
        // === 담당자 4개 드롭다운 (수정 모드에서만 노출) ===
        if (_isEdit) ...[
          _row(
            '상담/계약담당자',
            labelStyle,
            child: _userDropdown(
              label: '선택해 주세요',
              valueId: _managerId,
              requiredManager: false,
              onChanged: (v) {
                _managerId = v;
                if (!['접수', '상담'].contains(_statusLabel)) return;
                if (v != null && v.trim().isNotEmpty) {
                  _statusLabel = '상담';
                  if (_contact == '신규접수') _contact = '상담전환';
                } else {
                  _statusLabel = '접수';
                  if (_contact == '상담전환') _contact = '신규접수';
                }
              },
            ),
          ),
          _divider(),
          _row(
            '현장 정담당자',
            labelStyle,
            child: _userDropdown(
              label: '선택해 주세요',
              valueId: _siteMainId,
              onChanged: (v) => _siteMainId = v,
            ),
          ),
          _divider(),
          _row(
            '현장 부담당자',
            labelStyle,
            child: _userDropdown(
              label: '선택해 주세요',
              valueId: _siteSubId,
              onChanged: (v) => _siteSubId = v,
            ),
          ),
          _divider(),
          _row(
            '디자이너',
            labelStyle,
            child: _userDropdown(
              label: '선택해 주세요',
              valueId: _designerId,
              onChanged: (v) => _designerId = v,
            ),
          ),
          _divider(),
          if (_statusLabel == '계약' || _statusLabel == '시공중' || _statusLabel == '완료') ...[
            _row(
              '계약번호',
              labelStyle,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _contractNoController,
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        isDense: true,
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        hintText: '계약번호 입력 (예: a26-196)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: '계약번호 검색',
                    onPressed: () {
                      // 검색 또는 조회
                    },
                    icon: const Icon(Icons.search, size: 20),
                  ),
                ],
              ),
            ),
            _divider(),
          ],
        ],
      ];
}
