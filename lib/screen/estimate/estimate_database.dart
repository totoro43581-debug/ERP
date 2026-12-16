import 'package:hoho/service/erp_store.dart';
import 'estimate_amount.dart';

typedef EstimateManager = ({String id, String name});

class EstimateDatabase {
  static Future<List<EstimateManager>> managers() async {
    final result = await ErpStore.instance.collection('users').get();
    final users = <EstimateManager>[];
    for (final doc in result.docs) {
      final u = doc.data();
      final name = (u['displayName'] ?? u['name'] ?? '').toString().trim();
      if (u['isActive'] == true && name.isNotEmpty) {
        users.add((id: doc.id, name: name));
      }
    }
    return users..sort((a, b) => a.name.compareTo(b.name));
  }

  static final _records = ErpStore.instance.collection('estimates');
  static Future<Map<String, dynamic>> read(String id) async {
    final data = (await _records.doc(id).get()).data();
    if (data == null || data['isDeleted'] == true) {
      throw StateError('견적을 찾을 수 없습니다.');
    }
    return data;
  }

  static Future<void> save(String id, EstimateDraft draft,
      {EstimateManager? manager}) async {
    if (draft.error != null) throw StateError(draft.error!);
    await _records.doc(id).update({
      ...draft.toMap(),
      if (manager != null) ...{
        'managerUid': manager.id,
        'managerName': manager.name
      },
      'updatedAt': ErpStore.serverTime
    });
  }
}
