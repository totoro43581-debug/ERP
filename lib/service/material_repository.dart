import 'package:supabase_flutter/supabase_flutter.dart';

class MaterialRepository {
  final _db = Supabase.instance.client;
  Future<List<Map<String,String>>> load({bool includeInactive=false}) async {
    final query = _db.from('hoho_material_products').select();
    final rows = await (includeInactive ? query : query.eq('active',true)).order('product_name').order('id').limit(1000);
    return rows.map((r)=><String,String>{
      'active':r['active'].toString(),'id':r['id'].toString(),'category':r['category'].toString(),
      '제조사':r['manufacturer'].toString(),'품목':r['product_name'].toString(),
      '제품명 / 모델번호':r['model_no'].toString(),'규격':r['specification'].toString(),'비고':r['note'].toString(),
    }).toList();
  }
  Future<void> save(Map<String,String> p) async {
    final data = {'category':p['category'],'manufacturer':p['제조사'],'product_name':p['품목'],'model_no':p['제품명 / 모델번호'],'specification':p['규격'],'note':p['비고'],'active':p['active']!='false'};
    if(p['id']==null) {
      await _db.from('hoho_material_products').insert(data).select('id').single();
    } else {
      await _db.from('hoho_material_products').update(data).eq('id',p['id']!).select('id').single();
    }
  }
}
