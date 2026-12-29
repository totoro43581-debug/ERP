import 'package:supabase_flutter/supabase_flutter.dart';

class ProjectMaterialRepository {
  final _db = Supabase.instance.client;

  Future<Map<String, dynamic>> load(String projectId) async {
    if (projectId.trim().isEmpty) throw ArgumentError('프로젝트 ID가 필요합니다.');
    final result = await _db.rpc('hoho_project_material_read',
      params: {'project_key': projectId});
    return Map<String, dynamic>.from(result as Map);
  }

  Future<int> save(String projectId, int revision,
      List<Map<String, String>> rows, List<String> rooms, {
      required List<Map<String, String>> scopes,
      required List<String> excludedSlots,
    }) async {
    if (projectId.trim().isEmpty) throw ArgumentError('프로젝트 ID가 필요합니다.');
    final result = await _db.rpc('hoho_project_material_save', params: {
      'project_key': projectId,
      'expected_revision': revision,
      'material_rows': rows,
      'room_names': rooms,
      'material_scopes': scopes,
      'excluded_slots': excludedSlots,
    });
    return (result as num).toInt();
  }
}
