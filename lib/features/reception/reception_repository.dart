import 'package:supabase_flutter/supabase_flutter.dart';

class ReceptionRepository {
  const ReceptionRepository(this.db);
  final SupabaseClient db;

  Future<List<Map<String, dynamic>>> recent() async => await db
      .from('hoho_receptions')
      .select('customer_name,project,created_at')
      .order('created_at', ascending: false)
      .order('id', ascending: false)
      .limit(25);

  Future<void> add(String customer, String project) async {
    await db.from('hoho_receptions').insert({
      'customer_name': customer,
      'project': project,
    });
  }
}
