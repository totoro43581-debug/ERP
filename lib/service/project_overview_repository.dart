import 'package:hoho/service/erp_store.dart';

class ProjectOverviewRepository {
  Stream<QuerySnapshot<ErpData>> watch() => ErpStore.instance
      .collection('receptions').snapshots();

  static bool isProject(ErpData data) =>
      data['isDeleted'] != true &&
      const ['contract', 'construct', 'done'].contains(data['status']);

  Future<void> setPaymentChecked(String id, String stage, bool checked) async {
    if (id.isEmpty || !paymentLabels.containsKey(stage)) {
      throw ArgumentError('Invalid payment reference');
    }
    await ErpStore.instance.collection('receptions').doc(id).update({
      'pay${stage}Checked': checked,
      'updatedAt': ErpStore.serverTime,
    });
  }

  Future<void> saveField(String id, String field, String value) async {
    final allowed = {'contractNo', 'contractDate', 'projectOverviewMemo',
      for (final stage in paymentLabels.keys) ...['pay${stage}Date', 'pay${stage}Memo']};
    if (id.isEmpty || !allowed.contains(field)) throw ArgumentError('Invalid field');
    final collection = ErpStore.instance.collection('receptions');
    if (field == 'contractNo') {
      if (value.trim().isEmpty) throw StateError('계약번호를 입력하세요.');
      final records = await collection.get();
      if (records.docs.any((doc) => doc.id != id &&
          (doc.data()['contractNo'] ?? '').toString().trim().toLowerCase() == value.trim().toLowerCase())) {
        throw StateError('이미 사용 중인 계약번호입니다.');
      }
    }
    await collection.doc(id).update({field: value, 'updatedAt': ErpStore.serverTime});
  }

  Future<void> savePaymentAmount(String id, String stage, String input, ErpData original) async {
    if (id.isEmpty || !paymentLabels.containsKey(stage)) throw ArgumentError('Invalid payment reference');
    final amount = int.tryParse(input.replaceAll(',', '').trim());
    if (amount == null || amount < 0 || amount > 900000000000000) {
      throw StateError('0 이상의 원 단위 금액을 입력하세요.');
    }
    final doc = ErpStore.instance.collection('receptions').doc(id);
    final current = (await doc.get()).data();
    if (current == null || !isProject(current)) throw StateError('프로젝트를 다시 확인하세요.');
    if (current['pay${stage}Checked'] == true) throw StateError('입금 확인을 해제한 후 금액을 수정하세요.');
    if (current['autoCalc'] != true) throw StateError('수동 계산 계약은 계약 상세에서 공급가액과 부가세를 수정하세요.');
    int read(dynamic raw) {
      if (raw == null || raw == '') return 0;
      final n = num.tryParse(raw.toString().replaceAll(',', ''));
      if (n == null || !n.isFinite || n < 0 || n != n.truncateToDouble()) {
        throw StateError('기존 결제금액을 계약 상세에서 확인하세요.');
      }
      return n.toInt();
    }
    for (final p in paymentLabels.keys) {
      for (final suffix in ['Supply', 'Vat', 'Sum', 'Checked']) {
        final key = 'pay$p$suffix';
        if (current[key] != original[key]) throw StateError('결제 정보가 변경되었습니다. 목록을 다시 확인하세요.');
      }
    }
    // 기존 계약 자동계산의 원 단위 VAT 규칙을 유지하고 입력 합계는 변경하지 않는다.
    final vat = (amount + 5) ~/ 11;
    final supply = amount - vat;
    if ((supply + 5) ~/ 10 != vat) {
      throw StateError('자동계산으로 구성할 수 없는 합계입니다. 계약 상세에서 수정하세요.');
    }
    final patch = <String, dynamic>{
      'pay${stage}Supply': supply, 'pay${stage}Vat': vat, 'pay${stage}Sum': amount,
      'updatedAt': ErpStore.serverTime,
    };
    for (final suffix in ['Supply', 'Vat', 'Sum']) {
      var total = 0;
      for (final p in paymentLabels.keys) {
        final key = 'pay$p$suffix';
        total += read(patch.containsKey(key) ? patch[key] : current[key]);
      }
      patch['payTotal$suffix'] = total;
    }
    if (patch['payTotalSupply'] + patch['payTotalVat'] != patch['payTotalSum']) {
      throw StateError('기존 결제계획 합계가 일치하지 않습니다. 계약 상세를 확인하세요.');
    }
    await ErpStore.instance.commit([
      {...doc.action('update', patch), 'expectedPayload': current},
    ]);
  }

  static const paymentLabels = {
    'Deposit': '계약금', 'Start': '시작금', 'Mid1': '중도금1차',
    'Mid2': '중도금2차', 'Final': '막대금',
  };
}
