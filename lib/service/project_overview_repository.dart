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
    final allowed = {'contractNo', 'contractDate',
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

  static const paymentLabels = {
    'Deposit': '계약금', 'Start': '시작금', 'Mid1': '중도금1차',
    'Mid2': '중도금2차', 'Final': '막대금',
  };
}
