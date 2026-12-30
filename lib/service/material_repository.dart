import 'dart:typed_data';
import 'dart:math';
import 'dart:html' as html;
import 'package:supabase_flutter/supabase_flutter.dart';

class MaterialRepository {
  final _db = Supabase.instance.client;
  Future<List<String>> templateHeaders() async {
    final row=await _db.from('hoho_material_templates').select('headers').eq('version',1).single();
    return List<String>.from(row['headers'] as List);
  }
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
  Future<List<String>> manufacturers({required String category,bool includeInactive=false}) async {
    final names=<String>{};
    for(var offset=0;;offset+=500){
      var q=_db.from('hoho_material_products').select('manufacturer,id').eq('deleted',false);
      if(!includeInactive)q=q.eq('active',true);
      if(category!='전체')q=q.inFilter('category',category=='욕실'?['욕실','거실 욕실','안방 욕실']:[category]);
      final rows=await q.order('manufacturer').order('id').range(offset,offset+499);
      names.addAll(rows.map((r)=>r['manufacturer'].toString()).where((v)=>v.isNotEmpty&&v!='전체'));
      if(rows.length<500)break;
    }
    return names.toList()..sort();
  }
  Future<List<Map<String,String>>> page({required String category,String manufacturer='전체',String search='',String sort='제조사순',bool includeInactive=false,int offset=0,int size=48,bool picker=false}) async {
    var q=_db.from('hoho_material_products').select('id,category,manufacturer,product_name,model_no,specification,note,image_path,active').eq('deleted',false);
    if(!includeInactive)q=q.eq('active',true);
    if(category!='전체'){
      final names=category=='욕실'?['욕실','거실 욕실','안방 욕실']:picker&&category.endsWith('욕실')?[category,'욕실']:picker&&category=='가구'?['가구','주방','주방가구','신발장','붙박이장']:[category];
      q=q.inFilter('category',names);
    }
    if(manufacturer!='전체')q=q.eq('manufacturer',manufacturer);
    final term=search.trim().replaceAll(RegExp(r'[,()"\\%_*]'),' ');
    if(term.isNotEmpty){
      final pattern='*'+term+'*';
      q=q.or('manufacturer.ilike.$pattern,product_name.ilike.$pattern,model_no.ilike.$pattern,category.ilike.$pattern,specification.ilike.$pattern,note.ilike.$pattern'+(term.toLowerCase()=='lg'?',manufacturer.eq.LX Z:IN':''));
    }
    final rows=await q.order('category').order(sort=='제품명순'?'product_name':'manufacturer').order('product_name').order('id').range(offset,offset+size-1);
    return rows.map((r)=><String,String>{
      'imagePath':r['image_path']?.toString()??'', 'active':r['active'].toString(),'id':r['id'].toString(),'category':r['category'].toString(),
      '제조사':r['manufacturer'].toString(),'품목':r['product_name'].toString(),
      '제품명 / 모델번호':r['model_no'].toString(),'규격':r['specification'].toString(),'비고':r['note'].toString(),
    }).toList();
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
  Future<Map<String,String>?> findImportProduct(Map<String,String> p) async {
    final rows=await _db.from('hoho_material_products').select('id,category,manufacturer,product_name,model_no,specification,note,image_path,active,deleted').eq('category',p['category']!).ilike('manufacturer',p['제조사']!.replaceAll('%',r'\%').replaceAll('_',r'\_')).limit(1000);
    final matches=rows.where((r)=>r['manufacturer'].toString().trim().toLowerCase()==p['제조사']!.trim().toLowerCase() && r['model_no'].toString().trim().toLowerCase()==p['제품명 / 모델번호']!.trim().toLowerCase()).toList();
    if(rows.length>=1000)throw StateError('제조사 조회 한도 초과');
    if(matches.length>1)throw StateError('동일 모델번호가 여러 개 있습니다.');
    if(matches.isEmpty)return null;
    final r=matches.single;
    if(r['deleted']==true)throw StateError('삭제된 제품입니다.');
    return {'category':r['category'].toString(),'제조사':r['manufacturer'].toString(),'품목':r['product_name'].toString(),'제품명 / 모델번호':r['model_no'].toString(),'id':r['id'].toString(),'imagePath':r['image_path'].toString(),'active':r['active'].toString(),'규격':r['specification'].toString(),'비고':r['note'].toString()};
  }
  Future<void> setActive(String id,bool active) async {
    await _db.from('hoho_material_products').update({'active':active}).eq('id',id).eq('deleted',false).select('id').single();
  }
  Future<void> deleteProduct(String id) async {
    await _db.from('hoho_material_products').update({'deleted':true,'active':false}).eq('id',id).eq('deleted',false).select('id').single();
  }
  Future<Uint8List> _resizeImage(Uint8List bytes,String mime,int maxSide) async {
    final url=html.Url.createObjectUrlFromBlob(html.Blob([bytes],mime));
    try {
      final image=html.ImageElement();
      final loaded=image.onLoad.first;
      image.src=url;
      await Future.any([loaded,image.onError.first.then((_)=>throw FormatException('이미지 읽기 실패'))]).timeout(const Duration(seconds:20));
      final w=image.naturalWidth,h=image.naturalHeight;
      if(w<=0||h<=0||w*h>40000000)throw FormatException('이미지 해상도 제한 초과');
      final scale=min(1.0,maxSide/max(w,h));
      final canvas=html.CanvasElement(width:max(1,(w*scale).round()),height:max(1,(h*scale).round()));
      canvas.context2D..fillStyle='#ffffff'..fillRect(0,0,canvas.width!,canvas.height!)..drawImageScaled(image,0,0,canvas.width!,canvas.height!);
      final blob=await canvas.toBlob('image/jpeg',0.85);
      final reader=html.FileReader();
      final done=reader.onLoadEnd.first;
      reader.readAsArrayBuffer(blob);
      await done;
      final result=reader.result;
      return result is ByteBuffer?result.asUint8List():result as Uint8List;
    } finally {html.Url.revokeObjectUrl(url);}
  }
  Future<String> uploadImage(Uint8List bytes,String mime) async {
    final uid=_db.auth.currentUser!.id;
    final detail=await _resizeImage(bytes,mime,1600);
    final thumb=await _resizeImage(bytes,mime,320);
    const ext='jpg';
    final path='$uid/${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1<<30)}.v2.$ext';
    final storage=_db.storage.from('material-images');
    await storage.uploadBinary(path,detail,fileOptions:const FileOptions(contentType:'image/jpeg'));
    try {
      await storage.uploadBinary('$path.thumb.jpg',thumb,fileOptions:const FileOptions(contentType:'image/jpeg'));
    } catch (_) {
      try {await storage.remove([path]);} catch (_) {}
      rethrow;
    }
    return path;
  }
  Future<String> imageUrl(String path,{bool thumbnail=false})=>_db.storage.from('material-images').createSignedUrl(thumbnail&&path.endsWith('.v2.jpg')?'$path.thumb.jpg':path,3600);
  Future<void> save(Map<String,String> p,{Map<String,String>? expected}) async {
    final data = {'category':p['category'],'manufacturer':p['제조사'],'product_name':p['품목'],'model_no':p['제품명 / 모델번호'],'specification':p['규격'],'note':p['비고'],'image_path':p['imagePath']??'', 'active':p['active']!='false'};
    if(p['id']==null) {
      await _db.from('hoho_material_products').insert(data).select('id').single();
    } else {
      var update=_db.from('hoho_material_products').update(data).eq('id',p['id']!).eq('deleted',false);
      if(expected!=null){
        for(final e in {'category':'category','manufacturer':'제조사','product_name':'품목','model_no':'제품명 / 모델번호','specification':'규격','note':'비고','image_path':'imagePath'}.entries){
          update=update.eq(e.key,expected[e.value]!);
        }
        update=update.eq('active',expected['active']=='true');
      }
      await update.select('id').single();
    }
  }
}
