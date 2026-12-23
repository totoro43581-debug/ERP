import 'package:hoho/service/erp_store.dart';

class ProjectOverviewRepository {
  Stream<QuerySnapshot<ErpData>> watch() => ErpStore.instance
      .collection('receptions').snapshots();

  static bool isProject(ErpData data) =>
      data['isDeleted'] != true &&
      const ['contract', 'construct', 'done'].contains(data['status']);

  static const paymentLabels = {
    'Deposit': '계약금', 'Start': '시작금', 'Mid1': '중도금1차',
    'Mid2': '중도금2차', 'Final': '막대금',
  };
}
