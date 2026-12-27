import 'dart:typed_data';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

class MaterialRepository {
  final _db = Supabase.instance.client;
  Future<List<String>> categories() async {
    final rows=await _db.from('hoho_material_categories').select('name').order('name');
    return rows.map((r)=>r['name'].toString()).toList();
  }
  Future<bool> canAddCategory() async {
    final uid=_db.auth.currentUser?.id;
    if(uid==null)return false;
    return await _db.rpc('hoho_material_can_manage') == true;
  }
  Future<void> deleteCategory(String name) async {
    await _db.from('hoho_material_categories').delete().eq('name',name).select('name').single();
  }
  Future<void> addCategory(String name) async {
    await _db.from('hoho_material_categories').insert({'name':name.trim()}).select('name').single();
  }
  Future<List<Map<String,String>>> load({bool includeInactive=false}) async {
    final query = _db.from('hoho_material_products').select().eq('deleted',false);
    final rows = await (includeInactive ? query : query.eq('active',true)).order('product_name').order('id').limit(1000);
    return rows.map((r)=><String,String>{
      'imagePath':r['image_path']?.toString()??'', 'active':r['active'].toString(),'id':r['id'].toString(),'category':r['category'].toString(),
      '제조사':r['manufacturer'].toString(),'품목':r['product_name'].toString(),
      '제품명 / 모델번호':r['model_no'].toString(),'규격':r['specification'].toString(),'비고':r['note'].toString(),
    }).toList();
  }
  Future<void> setActive(String id,bool active) async {
    await _db.from('hoho_material_products').update({'active':active}).eq('id',id).eq('deleted',false).select('id').single();
  }
  Future<void> deleteProduct(String id) async {
    await _db.from('hoho_material_products').update({'deleted':true,'active':false}).eq('id',id).eq('deleted',false).select('id').single();
  }
  Future<String> uploadImage(Uint8List bytes,String mime) async {
    final uid=_db.auth.currentUser!.id;
    final ext={'image/jpeg':'jpg','image/png':'png','image/webp':'webp'}[mime]!;
    final path='$uid/${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1<<30)}.$ext';
    await _db.storage.from('material-images').uploadBinary(path,bytes,fileOptions:FileOptions(contentType:mime));
    return path;
  }
  Future<String> imageUrl(String path)=>_db.storage.from('material-images').createSignedUrl(path,3600);
  Future<void> save(Map<String,String> p) async {
    final data = {'category':p['category'],'manufacturer':p['제조사'],'product_name':p['품목'],'model_no':p['제품명 / 모델번호'],'specification':p['규격'],'note':p['비고'],'image_path':p['imagePath']??'', 'active':p['active']!='false'};
    if(p['id']==null) {
      await _db.from('hoho_material_products').insert(data).select('id').single();
    } else {
      await _db.from('hoho_material_products').update(data).eq('id',p['id']!).eq('deleted',false).select('id').single();
    }
  }
}
