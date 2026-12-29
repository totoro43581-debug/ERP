import 'dart:typed_data';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

class SitePhotoRepository {
  final _db=Supabase.instance.client;
  // Project-wide metadata in pages; keep only a few previews per trade.
  Future<Map<String,List<Map<String,dynamic>>>> _previews(String project,String table,String fields,int perTrade) async {
    final grouped=<String,List<Map<String,dynamic>>>{};
    const batch=500;
    for(var offset=0;;offset+=batch){
      final page=await _db.from(table).select(fields).eq('project_id',project)
        .order('created_at',ascending:false).order('id',ascending:false).range(offset,offset+batch-1);
      for(final row in page){
        final name=row['trade'].toString();
        final records=grouped.putIfAbsent(name,()=>[]);
        // One extra record lets the UI distinguish a truncated preview.
        if(records.length<=perTrade)records.add(Map<String,dynamic>.from(row));
      }
      if(page.length<batch)break;
    }
    return grouped;
  }
  Future<Map<String,List<Map<String,dynamic>>>> memoPreviews(String project)=>
    _previews(project,'hoho_site_memos','id,trade,memo,created_at',1);
  Future<Map<String,List<Map<String,dynamic>>>> photoPreviews(String project)=>
    _previews(project,'hoho_site_photos','id,trade,path,created_at',3);
  Future<Map<String,dynamic>> estimateTrades(String project) async {
    final result=await _db.rpc('hoho_site_estimate_trades',params:{'project_key':project});
    return Map<String,dynamic>.from(result as Map);
  }
  Future<List<Map<String,dynamic>>> memos(String project,String trade) async {
    final rows=await _db.from('hoho_site_memos').select('id,trade,memo,created_at')
      .eq('project_id',project).eq('trade',trade).order('created_at',ascending:false)
      .order('id',ascending:false).limit(100);
    return List<Map<String,dynamic>>.from(rows);
  }
  Future<void> addMemo(String project,String trade,String memo) async {
    await _db.from('hoho_site_memos').insert({'project_id':project,'trade':trade,'memo':memo});
  }
  Future<List<Map<String,dynamic>>> load(String project,String trade,int offset) async {
    final q=_db.from('hoho_site_photos').select().eq('project_id',project);
    final rows=await (trade=='전체'?q:q.eq('trade',trade)).order('created_at',ascending:false).order('id').range(offset,offset+47);
    return List<Map<String,dynamic>>.from(rows);
  }
  Future<String> url(String path)=>_db.storage.from('site-photos').createSignedUrl(path,900);
  Future<void> upload(String project,String trade,Uint8List bytes,String mime) async {
    if(bytes.length>10*1024*1024)throw FormatException('사진당 최대 10MB');
    final uid=_db.auth.currentUser!.id;
    final ext={'image/jpeg':'jpg','image/png':'png','image/webp':'webp'}[mime];
    if(ext==null)throw FormatException('JPG, PNG, WEBP 사진만 등록 가능합니다.');
    final path='$project/$uid/${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1<<30)}.$ext';
    final storage=_db.storage.from('site-photos');
    await storage.uploadBinary(path,bytes,fileOptions:FileOptions(contentType:mime));
    try {
      await _db.from('hoho_site_photos').insert({'project_id':project,'trade':trade,'path':path,'created_by':uid});
    } catch (_) {
      try {await storage.remove([path]);} catch (_) {}
      rethrow;
    }
  }
}
