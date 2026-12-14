import 'package:hoho/service/erp_store.dart';
import 'estimate_amount.dart';

class EstimateDatabase {
  static final _records = ErpStore.instance.collection('estimates');
  static Future<Map<String, dynamic>> read(String id) async {
    final data = (await _records.doc(id).get()).data();
    if (data == null || data['isDeleted'] == true)
      throw StateError('견적을 찾을 수 없습니다.');
    return data;
  }

  static Future<void> save(String id, EstimateDraft draft) async {
    if (draft.error != null) throw StateError(draft.error!);
    await _records
        .doc(id)
        .update({...draft.toMap(), 'updatedAt': ErpStore.serverTime});
  }
}
