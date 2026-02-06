// lib/screen/estimate/estimate_form_screen_web.dart
// ===================================================================
// 견적 작성 폼 (Web)
// - 저장하기(기본정보) 완료 후 진입하는 "견적서 작성" 화면
// - 2번째 참고 이미지 레이아웃 기반: 상단 정보 영역 + 좌(항목) / 우(합계 패널)
// - 현재는 UI 뼈대 + 기본정보 표시까지 구현 (세부 항목/합계 계산은 다음 단계)
// ===================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class EstimateFormScreenWeb extends StatelessWidget {
  final String estimateId;
  final Map<String, dynamic> base; // 기본정보(고객명/연락처/면적/주소/날짜 등)
  final VoidCallback onBack;

  const EstimateFormScreenWeb({
    super.key,
    required this.estimateId,
    required this.base,
    required this.onBack,
  });

  String _s(dynamic v) => (v ?? '').toString();

  @override
  Widget build(BuildContext context) {
    final customerName = _s(base['customerName']);
    final phone = _s(base['phoneFormatted'] ?? base['phone']);
    final email = _s(base['email']);
    final year = _s(base['year']);
    final address = _s(base['address']);
    final area = _s(base['area']);
    final managerName = _s(base['managerName']);

    final start = _tsToYmd(base['startDate']);
    final end = _tsToYmd(base['endDate']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 상단 헤더(우측 타이틀 느낌)
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
          child: Row(
            children: [
              TextButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('목록'),
              ),
              const Spacer(),
              const Text('오하우스 가격 정찰제  |  ',
                  style: TextStyle(fontSize: 14, color: Colors.black54)),
              const Text('인테리어 견적서',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const Divider(height: 1),

        // 상단 기본정보 영역(2번째 이미지 상단 폼 느낌)
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
          child: _TopInfoGrid(
            managerName: managerName,
            customerName: customerName,
            phone: phone,
            email: email,
            year: year,
            address: address,
            area: area,
            startDate: start,
            endDate: end,
          ),
        ),
        const Divider(height: 1),

        // 본문: 좌(항목 리스트) / 우(합계 패널)
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 좌측 항목 영역 (스크롤)
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
                  child: Column(
                    children: [
                      _SectionRow(title: '1. 철거', amountText: '4,154,100원'),
                      _SectionRow(title: '2. 바닥철거', amountText: '1원'),
                      _SectionRow(title: '3. 도배', amountText: '7,802,901원'),
                      _SectionRow(title: '4. 바닥', amountText: '0원'),
                      _SectionRow(title: '5. 중문', amountText: '1,285,700원'),
                      _SectionRow(title: '6. 방문/문틀', amountText: '425,402원'),
                      const SizedBox(height: 24),

                      // ✅ 다음 단계: Firestore에서 "공간별 항목" 불러와 칩/옵션/단가를 붙일 예정
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: const Text(
                          '다음 단계에서\n- 공간별 항목(칩)\n- 옵션 선택/수량/단가\n- 합계(우측 패널) 자동 계산\n을 연결합니다.',
                          style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 우측 합계 패널
              SizedBox(
                width: 520,
                child: _SummaryPanel(
                  totalText: '88,887,624원',
                  sections: const [
                    ('1. 철거', '4,154,100원'),
                    ('26. 안심서비스', '3,070,000원'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _tsToYmd(dynamic v) {
    if (v == null) return '';
    if (v is Timestamp) {
      final d = v.toDate();
      final y = d.year.toString().padLeft(4, '0');
      final m = d.month.toString().padLeft(2, '0');
      final dd = d.day.toString().padLeft(2, '0');
      return '$y-$m-$dd';
    }
    return _s(v);
  }
}

class _TopInfoGrid extends StatelessWidget {
  final String managerName;
  final String customerName;
  final String phone;
  final String email;
  final String year;
  final String address;
  final String area;
  final String startDate;
  final String endDate;

  const _TopInfoGrid({
    required this.managerName,
    required this.customerName,
    required this.phone,
    required this.email,
    required this.year,
    required this.address,
    required this.area,
    required this.startDate,
    required this.endDate,
  });

  Widget _label(String t) => Text(t, style: const TextStyle(fontSize: 11, color: Colors.black54));
  Widget _value(String t) => Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700));

  Widget _box({required Widget child}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE5E7EB)),
        color: Colors.white,
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: FlexColumnWidth(1),
        1: FlexColumnWidth(1),
        2: FlexColumnWidth(1),
        3: FlexColumnWidth(1),
      },
      children: [
        TableRow(
          children: [
            _box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('담당 매니저명'),
                const SizedBox(height: 6),
                _value(managerName),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: null,
                  items: const [],
                  onChanged: (_) {},
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: '선택해주세요',
                    border: OutlineInputBorder(),
                  ),
                ),
              ]),
            ),
            _box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('고객명'),
                const SizedBox(height: 8),
                TextField(
                  controller: TextEditingController(text: customerName),
                  readOnly: true,
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                ),
              ]),
            ),
            _box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('전화번호'),
                const SizedBox(height: 8),
                TextField(
                  controller: TextEditingController(text: phone),
                  readOnly: true,
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                ),
              ]),
            ),
            _box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('이메일'),
                const SizedBox(height: 8),
                TextField(
                  controller: TextEditingController(text: email),
                  readOnly: true,
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                ),
              ]),
            ),
          ],
        ),
        TableRow(
          children: [
            _box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('년식(준공일)/주소'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 80,
                      child: TextField(
                        controller: TextEditingController(text: year),
                        readOnly: true,
                        decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: TextEditingController(text: address),
                        readOnly: true,
                        decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                      ),
                    ),
                  ],
                ),
              ]),
            ),
            _box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('면적(공급면적/특층면적)'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 120,
                      child: TextField(
                        controller: TextEditingController(text: area),
                        readOnly: true,
                        decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: TextField(
                        readOnly: true,
                        decoration: InputDecoration(
                          isDense: true,
                          border: OutlineInputBorder(),
                          hintText: '특층면적',
                        ),
                      ),
                    ),
                  ],
                ),
              ]),
            ),
            _box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('공사 시작일'),
                const SizedBox(height: 8),
                _value(startDate),
              ]),
            ),
            _box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('공사 마감일'),
                const SizedBox(height: 8),
                _value(endDate),
              ]),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionRow extends StatelessWidget {
  final String title;
  final String amountText;

  const _SectionRow({required this.title, required this.amountText});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
          Text(amountText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  final String totalText;
  final List<(String, String)> sections;

  const _SummaryPanel({
    required this.totalText,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 상단 검정 박스 + 총합
        Container(
          height: 130,
          width: double.infinity,
          color: const Color(0xFF3A3A3A),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('총 견적금액 (공급가액+세액)',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
              const Spacer(),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  totalText,
                  style: const TextStyle(
                    color: Color(0xFF22C55E),
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('공간별견적합계',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                const Divider(height: 22),
                ...sections.map((e) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(child: Text(e.$1, style: const TextStyle(fontSize: 13))),
                        Text(e.$2, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
