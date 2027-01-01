import 'package:supabase_flutter/supabase_flutter.dart';

// Stable codes; preserve legacy labels. Unknown categories remain separate.
class TradeCatalog {
  static const defaults = <String, (String,List<String>)>{
    '01': ('공사준비', ['관리사무소', '동의서', '보양', '양중']),
    '02': ('철거', ['철거', '일반철거', '바닥철거', '폐기물']),
    '03': ('설비', ['설비', '급배수', '난방', '방수', '누수', '보일러', '가스', '배관공사']),
    '04': ('전기', ['전기', '전기시공', '전기자재', '조명', '통신']),
    '05': ('목공', ['목공', '목공시공', '목자재', '몰딩', '경량', '목수']),
    '06': ('창호', ['샷시', '샷시자재', '샷시시공', '샤시']),
    '07': ('금속·유리', ['잡철', '철물', '유리', '파티션']),
    '08': ('문·문틀', ['문/문틀', '문자재', '문틀자재', '문시공', '도어락', '방문/문틀']),
    '09': ('중문', ['중문', '중문자재', '중문시공', '자동문']),
    '10': ('타일', ['타일시공', '타일자재', '줄눈', '주방/현관타일', '베란다타일']),
    '11': ('욕실', ['도기', '수전', '욕실장', '욕실용품', '돔천정', '큐비클', '거실욕실', '안방욕실']),
    '12': ('도장', ['도장', '도장시공', '도장자재', '탄성코트']),
    '13': ('필름', ['필름', '필름시공', '필름자재', '필름작업']),
    '14': ('도배', ['도배', '도배시공', '도배지', '도배부자재']),
    '15': ('바닥', ['바닥시공', '바닥재', '방통']),
    '16': ('가구', ['가구', '주방가구', '일반가구', '상판', '가구시공', '주방가구(현장 미팅 이후 변동될 수 있습니다)']),
    '17': ('냉난방·환기', ['시스템에어컨', '환기장치']),
    '18': ('마무리', ['실리콘', '전체청소', '준공청소']),
    '19': ('기타공사', ['기타', '특수공사', '기타시공']),
    '20': ('현장관리비', ['현장소모품', '운반비', '주차비', '식대']),
    '21': ('인건비', ['현장관리 인건비', '보조인력', '직원']),
    '22': ('보험·안전관리비', ['산재보험', '고용보험', '안전관리비']),
    '23': ('AS', ['하자보수', 'AS자재', 'AS인건비']),
    '24': ('기타경비', ['기타 현장경비']),
  };
  static Map<String,(String,List<String>)> groups = defaults;
  static Set<String> inactive = {};
  static int revision = 0;
  static Map<String,dynamic> itemRules = {};
  static Future<List<Map<String,dynamic>>> load() async {
    final data = await Supabase.instance.client.from('hoho_trade_catalog').select('revision,groups,item_rules').eq('id',1).single();
    final rows = (data['groups'] as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
    groups = {for(final row in rows) row['code'].toString(): (row['name'].toString(), List<String>.from(row['aliases'] as List))};
    inactive = {for(final row in rows) if(row['active'] != true) row['code'].toString()};
    revision = data['revision'] as int;
    itemRules=Map<String,dynamic>.from(data['item_rules'] as Map);
    return rows;
  }
  static Future<void> save(int expected,List<Map<String,dynamic>> rows,{Map<String,dynamic>? rules}) async {
    await Supabase.instance.client.rpc('hoho_trade_save',params:{'expected':expected,'items':rows,if(rules!=null)'rules':rules});
    await load();
  }
  static String? codeFor(String name) {
    for(final entry in groups.entries) {
      if(entry.value.$1 == name || entry.value.$2.contains(name)) return entry.key;
    }
    return null;
  }
  /// Explicit item ownership takes precedence over legacy estimate headings.
  /// An empty explicit trade code means unclassified, not the old heading.
  static String? estimateCodeFor(String code,String group,{
    Map<String,dynamic>? rules,
    Map<String,(String,List<String>)>? catalog,
  }){
    final source=catalog??groups;
    final rule=(rules??itemRules)[code];
    if(rule is Map&&rule.containsKey('tradeCode')){
      final value=rule['tradeCode']?.toString()??'';
      return source.containsKey(value)?value:null;
    }
    for(final entry in source.entries){
      if(entry.value.$1==group||entry.value.$2.contains(group))return entry.key;
    }
    return null;
  }
  /// Minimal approved vendor directory. The server never returns payment or personal fields.
  static Future<List<Map<String,dynamic>>> approvedVendorChoices() async {
    final result=await Supabase.instance.client.rpc('hoho_approved_vendor_choices');
    return (result as List).map((v)=>Map<String,dynamic>.from(v as Map)).toList();
  }
  static List<String> stringValues(dynamic raw)=>raw is List?raw.whereType<String>().where((s)=>s.trim().isNotEmpty).toSet().toList():[];
  static List<String> registeredVendorCategories(Map<String,dynamic> vendor){
    if(vendor['vendorCategories'] is List)return stringValues(vendor['vendorCategories']);
    final primary=(vendor['category']??'').toString();
    return primary.isEmpty?[]:[primary];
  }
  static List<Map<String,dynamic>> vendorsForItems(List<Map<String,dynamic>> vendors,Iterable<String> codes){
    final items=codes.where((s)=>s.isNotEmpty).toSet();
    return vendors.where((v){
      final allowed=stringValues(v['estimateItemCodes']);
      return items.isEmpty||allowed.isEmpty||items.every(allowed.contains);
    }).toList();
  }
  static List<Map<String,dynamic>> vendorsForMaterial(List<Map<String,dynamic>> vendors,String category,String part){
    return vendors.where((v){
      final entries=v['materialCapabilities'];
      if(entries is! List||entries.isEmpty)return true;
      return entries.whereType<Map>().any((e)=>e['category']==category&&(e['part']==''||e['part']==part));
    }).toList();
  }
  static List<Map<String,dynamic>> vendorCandidates(Iterable<Map<String,dynamic>> vendors,String category){
    if(category.trim().isEmpty)return [];
    final unique=<String,Map<String,dynamic>>{};
    for(final v in vendors){
      final id=(v['id']??'').toString();
      if(id.isEmpty||!registeredVendorCategories(v).contains(category)||(v['name']??'').toString().trim().isEmpty)continue;
      if(v['isDeleted']==true||(v.containsKey('status')&&v['status']!='승인'))continue;
      unique[id]={...v,'category':category};
    }
    return unique.values.toList();
  }
  /// The registered vendor categories of a trade are the only candidate pool.
  static List<String> vendorCategoriesForTrade(String? code,{
    Map<String,(String,List<String>)>? catalog,
    Set<String>? inactiveCodes,
  }){
    if(code==null||(inactiveCodes??inactive).contains(code))return [];
    return ((catalog??groups)[code]?.$2??const <String>[]).toSet().toList();
  }
  static List<Map<String,dynamic>> vendorsInCategories(
    Iterable<Map<String,dynamic>> vendors,Iterable<String> categories,
  ){
    final unique=<String,Map<String,dynamic>>{};
    for(final category in categories){
      for(final v in vendorCandidates(vendors,category)){
        unique[v['id'].toString()]=v;
      }
    }
    return unique.values.toList()..sort((a,b)=>a['name'].toString().compareTo(b['name'].toString()));
  }
  /// Explicitly linked contractor is a candidate restriction, not an assignment.
  /// Legacy defaults lack the marker and remain ignored.
  static String linkedVendorId(String code,{Map<String,dynamic>? rules}){
    final value=(rules??itemRules)[code];
    return value is Map&&value['vendorLinked']==true?(value['workVendorId']??'').toString():'';
  }
  static List<String> linkedVendorIds(String code,{Map<String,dynamic>? rules}){
    final value=(rules??itemRules)[code];
    if(value is Map&&value['vendorIds'] is List)return (value['vendorIds'] as List).whereType<String>().where((id)=>id.isNotEmpty).toSet().toList();
    final old=linkedVendorId(code,rules:rules);
    return old.isEmpty?[]:[old];
  }
  static List<Map<String,dynamic>> restrictLinkedVendors(List<Map<String,dynamic>> candidates,Iterable<String> ids){
    final selected=ids.toSet();
    return selected.isEmpty?candidates:candidates.where((v)=>selected.contains(v['id'])).toList();
  }
  static List<Map<String,dynamic>> restrictLinkedVendor(List<Map<String,dynamic>> candidates,String linkedId)=>
    linkedId.isEmpty?candidates:candidates.where((v)=>v['id']==linkedId).toList();
  // Legacy item vendor metadata remains readable for compatibility, but
  // new assignments use the trade's registered vendor categories.
  // Vendor rules identify candidates, never a project assignment.
  // Legacy preferred vendor IDs are deliberately ignored.
  static ({String category}) itemVendorRule(String code,{required bool supply,Map<String,dynamic>? rules}){
    final value=(rules??itemRules)[code];
    final role=supply?'supply':'work';
    return (category:value is Map?(value['${role}VendorCategory']??'').toString():'',);
  }
  static String label(String code) => groups[code]?.$1 ?? code;
  static List<String> get vendorCategories => {
    for(final entry in groups.entries) if(!inactive.contains(entry.key)) ...entry.value.$2.where((name)=>!const {
      '배관공사','목수','샤시','방문/문틀','주방/현관타일','베란다타일','거실욕실','안방욕실','필름작업','주방가구(현장 미팅 이후 변동될 수 있습니다)','기타시공'
    }.contains(name)),
  }.toList();
}
