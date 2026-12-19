part of '../../estimate_list_screen_web.dart';

extension _EstimateTable on _EstimateListScreenWebState {
  Widget _buildTable() {
    return StreamBuilder<QuerySnapshot>(
      stream: ErpStore.instance
          .collection(_EstimateListScreenWebState.kCollection)
          .snapshots(includeMetadataChanges: true),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('오류 발생: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final raw = snapshot.data!.docs.toList();
        final visible = raw
            .where((d) => _notDeleted(d.data() as Map<String, dynamic>))
            .toList();

        visible.sort((a, b) {
          final A =
              WebListUtils.pickCreatedAt(a.data() as Map<String, dynamic>);
          final B =
              WebListUtils.pickCreatedAt(b.data() as Map<String, dynamic>);
          return B.compareTo(A);
        });

        final filteredAll = visible
            .where((d) => _matchQuery(d.data() as Map<String, dynamic>))
            .toList();
        final filtered = filteredAll.take(_limit).toList();
        final total = filteredAll.length;

        if (filtered.isEmpty) {
          return const Center(child: Text('표시할 견적 데이터가 없습니다.'));
        }

        return ResponsiveGrid(
            onDetail: null,
            onEdit: (id) => widget.onEditTap?.call(id),
            selected: _selectedDocs,
            onSelect: _toggleSelection,
            customCell: (key, entry) {
              if (key == '견적서') {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => _openEstimatePreview(entry.id, entry.data, customerMode: true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xff22c55e),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('고객용', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => _openEstimatePreview(entry.id, entry.data, customerMode: false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xff0e7490),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('매니저용', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(entry.values[key] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
              );
            },
            columnWidths: const {
              '번호': 52,
              '고객명': 84,
              '연락처': 132,
              '견적서': 148,
              '주소': 192,
              '견적금액': 144,
              '면적': 80,
              '매니저': 94,
              '공사시작일': 112,
              '공사마감일': 112,
              '등록일': 138
            },
            priority: const [
              '고객명',
              '주소',
              '견적서',
              '연락처',
              '등록일',
              '매니저',
              '번호',
              '면적',
              '견적금액',
              '공사시작일',
              '공사마감일'
            ],
            actionWidth: 144,
            actions: (id) {
              final doc = filtered.where((d) => d.id == id).isNotEmpty
                  ? filtered.firstWhere((d) => d.id == id)
                  : (filtered.isNotEmpty ? filtered.first : null);
              final data = doc != null ? (doc.data() as Map<String, dynamic>) : <String, dynamic>{};
              return Row(mainAxisSize: MainAxisSize.min, children: [
                WebCommonButton.pill(
                    text: '계약',
                    onPressed: () => widget.onContract?.call(id, data),
                    type: WebButtonType.neutral,
                    minWidth: 52,
                    height: 28),
                const SizedBox(width: 6),
                WebCommonButton.pill(
                    text: '수정',
                    onPressed: () => widget.onEditTap?.call(id),
                    type: WebButtonType.edit,
                    minWidth: 52,
                    height: 28)
              ]);
            },
            entries: List.generate(filtered.length, (i) {
              final doc = filtered[i];
              final data = doc.data() as Map<String, dynamic>;

              final customerName = _s(data['customerName']);
              final phone =
                  _s(data['phone1'] ?? data['phoneFormatted'] ?? data['phone']);
              final estimateTitle = _s(data['estimateTitle'] ??
                  data['estimateNo'] ??
                  data['estimateName']);

              final address = _s(data['address1']).isNotEmpty
                  ? '${_s(data['address1'])} ${_s(data['address2'])}'.trim()
                  : _s(data['address']);

              // 면적: area(기존) or areaSupply/areaExclusive
              final area = _s(data['area']).isNotEmpty
                  ? _s(data['area'])
                  : (() {
                      final s = _s(data['areaSupply'] ?? data['area1']);
                      final e = _s(data['areaExclusive'] ?? data['area2']);
                      if (s.isEmpty && e.isEmpty) return '';
                      if (s.isNotEmpty && e.isNotEmpty) return '$s/$e';
                      return s.isNotEmpty ? s : e;
                    })();

              final managerName = _s(data['managerName'] ?? data['manager']);
              final startDate =
                  _dateOnly(data['constructionStart'] ?? data['startDate']);
              final endDate =
                  _dateOnly(data['constructionEnd'] ?? data['endDate']);
              final createdAtText = WebListUtils.formatCreatedAt(data);

              return (
                id: doc.id,
                data: {...data, 'id': doc.id},
                values: <String, String>{
                  '번호': (total - i).toString(),
                  '고객명': customerName,
                  '연락처': phone,
                  '견적서': estimateTitle.isEmpty ? '인테리어 견적서' : estimateTitle,
                  '주소': address,
                  '견적금액': won((data['estimateTotal'] as num?)?.toInt() ?? 0),
                  '면적': area,
                  '매니저': managerName,
                  '공사시작일': startDate,
                  '공사마감일': endDate,
                  '등록일': createdAtText
                }
              );
            }));
      },
    );
  }

}
