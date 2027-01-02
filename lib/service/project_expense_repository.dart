import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProjectExpenseRepository {
  static int includedAmount(int supply) => supply + (supply + 5) ~/ 10;
  Future<Map<String,dynamic>> page({required String filter,required String search,required String dateKey,DateTime? from,DateTime? to,required String sort,required bool ascending,required int page,required int size}) async {
    final result=await Supabase.instance.client.rpc('hoho_expense_page',params:{
      'filter_key':filter,'search_key':search,'date_key':dateKey,
      'from_day':from?.toIso8601String().split('T').first,'to_day':to?.toIso8601String().split('T').first,
      'sort_key':sort,'ascending_order':ascending,'page_no':page,'page_size':size,
    });
    return Map<String,dynamic>.from(result as Map);
  }
  Future<void> accounting(Map<String,dynamic> row,String field,dynamic value) async {
    await Supabase.instance.client.rpc('hoho_expense_accounting',params:{'expense_key':row['id'],'expected':row['accounting_revision'],'field_key':field,'new_value':value});
  }
  Future<void> setColor(String projectId, String id, String color) async {
    await Supabase.instance.client.rpc('hoho_expense_color', params: {'project_key':projectId,'expense_key':id,'color_key':color});
  }
  Future<void> delete(String projectId, String id) async {
    await Supabase.instance.client.rpc('hoho_expense_delete', params: {'project_key': projectId, 'expense_key': id});
  }
  static String newId() {
    final r = Random.secure();
    final b = List.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0,8)}-${h.substring(8,12)}-${h.substring(12,16)}-${h.substring(16,20)}-${h.substring(20)}';
  }
  Future<Map<String,dynamic>> context(String projectId) async {
    final result=await Supabase.instance.client.rpc('hoho_expense_context',params:{'project_key':projectId});
    return Map<String,dynamic>.from(result as Map);
  }
  Future<List<Map<String,dynamic>>> load([String? projectId]) async {
    final result = await Supabase.instance.client.rpc(projectId==null?'hoho_expense_read':'hoho_expense_read_linked', params: {'project_key': projectId});
    return (result as List).map((e) => Map<String,dynamic>.from(e as Map)).toList();
  }
  Future<void> confirmDate(String projectId, String id, DateTime date) async {
    await Supabase.instance.client.rpc('hoho_expense_confirm_date', params: {
      'project_key': projectId, 'expense_key': id, 'confirmed_date': date.toIso8601String().split('T').first,
    });
  }
  Future<void> saveBatch(String projectId, List<Map<String,dynamic>> rows, Map<String,DateTime> dates,{int? catalogRevision}) async {
    await Supabase.instance.client.rpc('hoho_expense_save_linked_batch', params: {
      'expected_catalog_revision':catalogRevision,
      'project_key':projectId,'entries':rows,
      'dates':[for(final e in dates.entries) {'id':e.key,'date':e.value.toIso8601String().split('T').first}],
    });
  }
  Future<void> save(String projectId, List<Map<String,dynamic>> rows) async {
    await Supabase.instance.client.rpc('hoho_expense_save', params: {'project_key': projectId, 'entries': rows});
  }
}
