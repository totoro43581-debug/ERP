import 'package:supabase_flutter/supabase_flutter.dart';
import 'trade_catalog.dart';
import 'project_margin.dart';

class ProjectSettlementRepository {
  Future<ProjectSettlement> load(String projectId) async {
    if(projectId.trim().isEmpty)throw StateError('프로젝트 식별 정보 없음');
    final raw=await Supabase.instance.client.rpc('hoho_project_settlement_read',params:{'project_key':projectId});
    return ProjectSettlement(Map<String,dynamic>.from(raw as Map));
  }
}

class SettlementPayment {
  final String stage,date;
  final int? supply,vat,total;
  final bool checked;
  const SettlementPayment(this.stage,this.date,this.supply,this.vat,this.total,this.checked);
  bool get valid=>supply!=null&&vat!=null&&total!=null&&supply! + vat! == total;
}

class SettlementTrade {
  final String label;
  final num customer,execution;
  const SettlementTrade(this.label,this.customer,this.execution);
  num get margin=>customer-execution;
  num? get rate=>customer>0?margin/customer*100:null;
  // Operational cost variance, not accounting profit.
  num get executionDifference=>execution-customer;
  num? get executionDifferenceRate=>ProjectMargin.executionRate(customer,execution);
}

/// Read-only provisional figures. Never substitutes a missing contract amount.
class ProjectSettlement {
  final Map<String,dynamic> data;
  ProjectSettlement(this.data);
  static int? money(dynamic value){
    if(value==null)return null;
    final s=value.toString().trim().replaceAll(',','');
    if(!RegExp(r'^\d+(\.0+)?$').hasMatch(s))return null;
    final n=int.tryParse(s.split('.').first);
    return n!=null&&n<=9007199254740991?n:null;
  }
  static List<Map<String,dynamic>> maps(dynamic value)=>value is List?value.whereType<Map>().map((v)=>Map<String,dynamic>.from(v)).toList():[];
  int? get supply=>money(data['contractSupply']);
  int? get vat=>money(data['contractVat']);
  int? get total=>money(data['contractTotal']);
  bool get validContract=>supply!=null&&vat!=null&&total!=null&&total!>0&&supply! + vat! == total;
  bool get isTestProject=>data['isTestProject']==true;
  int get excludedTestCount=>money(data['excludedTestCount'])??0;
  String get source=>(data['estimateSource']??'none').toString();
  List<SettlementPayment> get payments=>maps(data['payments']).map((p){
    // An entirely unused stage is zero; partially missing values remain invalid.
    final empty=['supply','vat','total'].every((k)=>p[k]==null||p[k]=='');
    return SettlementPayment((p['stage']??'').toString(),(p['date']??'').toString(),
      empty?0:money(p['supply']),empty?0:money(p['vat']),empty?0:money(p['total']),p['checked']==true||p['checked']=='true');
  }).toList();
  bool get validPlan {
    final p=payments;
    return validContract&&p.length==5&&p.map((x)=>x.stage).toSet().length==5&&p.every((x)=>x.valid)&&
      p.fold<int>(0,(s,x)=>s+x.supply!)==supply&&p.fold<int>(0,(s,x)=>s+x.vat!)==vat&&p.fold<int>(0,(s,x)=>s+x.total!)==total;
  }
  int? get received=>validPlan?payments.where((p)=>p.checked).fold<int>(0,(s,p)=>s+p.total!):null;
  int? get receivable=>received==null?null:total!-received!;
  Map get _expenses=>data['expenses'] as Map;
  int get execution=>money(_expenses['supply'])??(throw StateError('지출 합계 오류'));
  int get expenseTotal=>money(_expenses['total'])??(throw StateError('지출 합계 오류'));
  int get paid=>money(_expenses['paidTotal'])??(throw StateError('지급 합계 오류'));
  int get unpaid=>money(_expenses['unpaidTotal'])??(throw StateError('미지급 합계 오류'));
  int get undated=>money(_expenses['undatedTotal'])??(throw StateError('날짜 미확정 합계 오류'));
  int get count=>money(_expenses['count'])??0;
  int get undatedCount=>money(_expenses['undatedCount'])??0;
  int get invalidPaidCount=>money(_expenses['invalidPaidCount'])??0;
  int get legacyCount=>money(_expenses['unclassifiedCount'])??0;
  int? get margin=>validContract?supply!-execution:null;
  num? get rate=>margin!=null&&supply!>0?margin!/supply!*100:null;
  int? get cashBalance=>received==null?null:received!-paid;
  bool get costTotalsValid=>paid+unpaid+undated==expenseTotal;
  bool get hasLineAmounts=>source!='none'&&maps(data['estimateLines']).isNotEmpty&&maps(data['estimateLines']).every((l){
    final n=num.tryParse('${l['amount']}');return n!=null&&n.isFinite;
  });
  List<SettlementTrade> get trades {
    if(!hasLineAmounts)return [];
    final raw=data['tradeCatalog'];
    if(raw is! Map)return [];
    final catalog=<String,(String,List<String>)>{
      for(final g in maps(raw['groups']))g['code'].toString():(g['name'].toString(),List<String>.from(g['aliases'] as List)),
    };
    final rules=Map<String,dynamic>.from(raw['item_rules'] as Map? ?? {});
    final gross=<String,num>{},cost=<String,num>{},labels=<String,String>{};
    String key(String? code,String legacy,{String? stored}){
      if(code!=null&&code.isNotEmpty){labels[code]=catalog[code]?.$1??(stored?.isNotEmpty==true?stored!:'공종 $code');return code;}
      final k='legacy:$legacy';labels[k]=legacy.isEmpty?'미분류':'미연결: $legacy';return k;
    }
    for(final l in maps(data['estimateLines'])){
      final n=num.parse('${l['amount']}');if(n==0)continue;
      final g=(l['group']??'').toString();
      final k=key(TradeCatalog.estimateCodeFor((l['code']??'').toString(),g,rules:rules,catalog:catalog),g);
      gross[k]=(gross[k]??0)+n;
    }
    for(final e in maps(data['costGroups'])){
      final category=(e['category']??'').toString();
      final saved=(e['trade_code']??'').toString();
      String? code=saved.isEmpty?null:saved;
      if(code==null){for(final g in catalog.entries){if(g.value.$1==category||g.value.$2.contains(category)){code=g.key;break;}}}
      final k=key(code,category,stored:(e['trade_name']??'').toString());
      cost[k]=(cost[k]??0)+(money(e['supply'])??(throw StateError('공종 지출 오류')));
    }
    return [for(final k in {...gross.keys,...cost.keys})SettlementTrade(labels[k]!, (gross[k]??0)*10/11,cost[k]??0)];
  }
  num? get estimateGross=>hasLineAmounts?maps(data['estimateLines']).fold<num>(0,(sum,l)=>sum+num.parse('${l['amount']}')):null;
  static bool reconciledAmounts(num? estimateGross,int? contractTotal,int? contractSupply)=>estimateGross!=null&&contractTotal!=null&&contractSupply!=null&&(estimateGross-contractTotal).abs()<0.000001&&(estimateGross*10/11-contractSupply).abs()<=1;
  // Contract reconciliation is a warning, not a condition for estimate-based margins.
  bool get estimateMatchesContract=>validContract&&reconciledAmounts(estimateGross,total,supply);
  bool get canCalculateTradeMargin=>hasLineAmounts&&data['tradeCatalog'] is Map&&data['costGroups'] is List&&trades.fold<num>(0,(sum,t)=>sum+t.execution)==execution;
  num? get estimateSupply=>estimateGross==null?null:estimateGross!*10/11;
  num? get estimateMargin=>canCalculateTradeMargin?estimateSupply!-execution:null;
  num? get estimateRate=>estimateMargin!=null&&estimateSupply!>0?estimateMargin!/estimateSupply!*100:null;
  num? get estimateExecutionDifference=>estimateMargin==null?null:-estimateMargin!;
  num? get estimateExecutionDifferenceRate=>canCalculateTradeMargin?ProjectMargin.executionRate(estimateSupply,execution):null;
  num? get contractExecutionDifference=>margin==null?null:-margin!;
  num? get contractExecutionDifferenceRate=>validContract?ProjectMargin.executionRate(supply,execution):null;
  num? get contractDifference=>validContract&&hasLineAmounts?supply!-trades.fold<num>(0,(s,t)=>s+t.customer):null;
}
