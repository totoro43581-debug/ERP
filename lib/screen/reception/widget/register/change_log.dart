part of '../../reception_register_screen_web.dart';

extension _ChangeLog on _ReceptionRegisterScreenWebState {
  String get _actor {
    final user = Supabase.instance.client.auth.currentUser;
    return _userById[user?.id]?.name ?? user?.userMetadata?['name']?.toString() ?? user?.id ?? '미확인';
  }

  Future<void> _saveEdit(ErpData map) async {
    final doc = ErpStore.instance.collection('receptions').doc(widget.editingDocId!);
    const fields = {
      'customerName': '고객명',
      'phone1': '연락처',
      'phone2': '부연락처',
      'address1': '주소',
      'address2': '상세주소',
      'project': '프로젝트',
      'area': '평수',
      'memo': '상담요청',
      'contactState': '연락 상태',
      'statusReason': '보류/취소 사유',
      'status': '진행상태',
      'managerName': '상담 담당자',
      'siteMainName': '현장 정담당자',
      'siteSubName': '현장 부담당자',
      'designerName': '디자이너',
      'reservationDateTime': '상담예약',
      'callbackAt': '재연락',
      'branch': '지점',
      'region': '지역',
      'workScope': '시공 범위',
      'budgetWon': '예산',
      'expansion': '확장',
      'emptyStatus': '공실',
      'constructStart': '시공 시작',
      'constructEnd': '시공 종료',
      'moveInDate': '입주일',
      'consultMethod': '상담방법',
      'type': '유형',
      'receptionSource': '접수유형',
      'consultRounds': '상담 차수',
      'contractDate': '계약일자',
      'contractEstimate': '계약 견적서',
      'payTotalSum': '계약금액',
      'autoCalc': '자동계산',
      'siteFinalEstimatePublic': '견적 공개',
      'sitePhotoPublic': '사진 공개'
    };
    final changed = <String>[];
    for (final entry in fields.entries) {
      final k = entry.key;
      if (!map.containsKey(k)) continue;
      final before = (_original[k] ?? '').toString(), after = (map[k] ?? '').toString();
      if (before == after) continue;
      changed.add(
          ['status', 'contactState', 'managerName', 'reservationDateTime', 'callbackAt', 'branch'].contains(k)
              ? '${entry.value} ${before.isEmpty ? "-" : before} → ${after.isEmpty ? "-" : after}'
              : entry.value);
    }
    // Compare the original payload before saving, including legacy records
    // without updatedAt. The server-side check must also run atomically.
    final latest = await doc.get();
    if (!latest.exists || jsonEncode(latest.data()) != jsonEncode(_original)) {
      throw StateError('RECEPTION_CONFLICT');
    }
    await ErpStore.instance.commit([
      {...doc.action('update', {...map, 'updatedAt': ErpStore.serverTime}),
        'expectedPayload': _original},
      {
        'op': 'add',
        'parent': doc.id,
        'kind': 'consultationLogs',
        'data': {
          'event': 'receptionChange',
          'actor': _actor,
          'actorId': Supabase.instance.client.auth.currentUser?.id,
          'changes': changed.isEmpty ? (widget.contractOnly ? '계약 정보 저장' : '접수 정보 저장') : changed.join(', '),
          'createdAt': ErpStore.serverTime
        }
      }
    ]);
  }
}
