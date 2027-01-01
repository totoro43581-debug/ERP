import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/estimate/estimate_catalog.dart';
import 'package:hoho/screen/project/widget/project_order_tab.dart';
import 'package:hoho/service/estimate_material_analyzer.dart';
import 'package:hoho/service/project_margin.dart';
import 'package:hoho/service/trade_catalog.dart';

/// Synthetic QA only: never initialize Supabase or write to the live database.
typedef Item = ({String code,String trade,List<String> rooms,List<(String,String)> materials,String mode});
Item item(String code,String trade,List<String> rooms,List<(String,String)> materials,{String mode='fixed'})
  =>(code:code,trade:trade,rooms:rooms,materials:materials,mode:mode);

class Scenario {
  final String name;
  final List<Item> items;
  final Set<String> expectedRooms;
  final int expectedSlots;
  const Scenario(this.name,this.items,this.expectedRooms,this.expectedSlots);
}

final scenarios=<Scenario>[
  Scenario('현관·가구 부분공사',[
    item('05-001','09',['현관'],[('중문','중문')]),
    item('07-003','16',['현관'],[('가구','신발장')]),
    item('07-001','16',['안방'],[('가구','붙박이장')]),
  ],{'현관','안방'},3),
  Scenario('전체 리모델링',[
    item('01-001','02',[],[],mode:'none'),
    item('03-001','14',['거실','안방','방1'],[('도배지','벽·천장')]),
    item('04-001','15',['거실','안방','방1'],[('바닥재','바닥')]),
    item('07-003','16',['현관'],[('가구','신발장')]),
    item('08-001','16',['주방'],[('가구','EP마감')]),
    item('09-001','11',['거실 욕실'],[('거실 욕실','거울')]),
  ],{'거실','안방','방1','현관','주방','거실 욕실'},9),
  Scenario('욕실 한 곳만 공사',[
    item('09-001','11',['거실 욕실'],[('거실 욕실','거울')]),
    item('10-001','11',[],[],mode:'excluded'),
  ],{'거실 욕실'},1),
  Scenario('복수 공간·복수 마감재',[
    item('07-001','16',['안방','방2'],[('가구','붙박이장'),('필름','문틀')]),
    item('16-001','13',['거실'],[('필름','창틀')]),
  ],{'안방','방2','거실'},5),
  Scenario('안심서비스 공종 분리',[
    item('23-002','01',[],[],mode:'none'),
    item('23-004','22',[],[],mode:'none'),
    item('05-001','09',['현관'],[('중문','중문')]),
  ],{'현관'},1),
  Scenario('공간 미확정·추가 확인',[
    item('07-003','16',['현관'],[('가구','신발장')]),
    item('07-001','16',[],[('가구','붙박이장')],mode:'choose'),
    item('03-001','14',[],[('도배지','벽·천장')],mode:'choose'),
  ],{'현관'},1),
];

final byCode=<String,(String,String)>{
  for(final group in estimateCatalog.entries)
    for(final i in group.value)i.$1:(group.key,i.$2),
};

String vendorId(String trade,int n)=>'qa-v-$trade-$n';

/// 24 trades x 10 vendors. Each trade has 8 approved, 1 pending, 1 deleted.
List<Map<String,dynamic>> sampleVendors()=>[
  for(final g in TradeCatalog.defaults.entries)
    for(var n=1;n<=10;n++)
      {'id':vendorId(g.key,n),'name':'[QA] ${g.value.$1} 업체 $n',
       'category':g.value.$2.first,'status':n==9?'미승인':'승인','isDeleted':n==10},
];

List<Map<String,dynamic>> sampleGroups()=>[
  for(final g in TradeCatalog.defaults.entries)
    {'code':g.key,'name':g.value.$1,'aliases':g.value.$2,'active':true},
];

List<String> linkedIds(String trade,int variant)=>switch(variant){
  0=>[],
  1=>[vendorId(trade,1),vendorId(trade,2)],
  2=>[vendorId(trade,1)],
  3=>['qa-missing'],
  4=>[vendorId(trade=='02'?'16':'02',1)],
  5=>[vendorId(trade,9),vendorId(trade,10)],
  6=>[vendorId(trade,1)],
  _=>[vendorId(trade,1)],
};

int expectedVendors(int variant)=>[8,2,1,0,0,0,1,0][variant];

Map<String,dynamic> fixtureRule(Item i,int variant)=>{
  'tradeCode':i.trade,
  'mode':i.mode=='excluded'?'none':i.mode,
  'rooms':i.rooms,
  'category':i.materials.isEmpty?'':i.materials.first.$1,
  'part':i.materials.isEmpty?'':i.materials.first.$2,
  if(i.materials.length>1)'materials':[for(final m in i.materials){'category':m.$1,'part':m.$2}],
  'vendorIds':linkedIds(i.trade,variant),
};

void main(){
  group('isolated synthetic ERP projects',(){
    for(final scenario in scenarios){
      for(var variant=0;variant<8;variant++){
        final v=variant;
        test('${scenario.name} / 업체 조건 ${v+1}',(){
          final oldGroups=TradeCatalog.groups,oldRules=TradeCatalog.itemRules,oldInactive=TradeCatalog.inactive;
          addTearDown(()=>TradeCatalog.groups=oldGroups);
          addTearDown(()=>TradeCatalog.itemRules=oldRules);
          addTearDown(()=>TradeCatalog.inactive=oldInactive);
          TradeCatalog.groups=TradeCatalog.defaults;
          TradeCatalog.inactive={};
          final rules=<String,dynamic>{for(final i in scenario.items)i.code:fixtureRule(i,v)};
          TradeCatalog.itemRules=rules;
          final vendors=sampleVendors();
          expect(vendors.length,240);
          if(v==6||v==7){
            // Item-level capabilities: approved vendor may serve only listed items.
            for(final vendor in vendors.where((e)=>e['id'].toString().endsWith('-1'))){
              vendor['estimateItemCodes']=v==6
                ?scenario.items.map((i)=>i.code).toList()
                :['qa-unrelated-item'];
            }
          }
          final lines=<Map<String,dynamic>>[
            for(final i in scenario.items)
              {'code':i.code,'group':byCode[i.code]!.$1,'name':byCode[i.code]!.$2,
               'quantity':i.mode=='excluded'?0:v+1,
               'isExcluded':i.mode=='excluded','amount':i.mode=='excluded'?0:110000*(v+1)},
          ];
          final scopes=EstimateMaterialAnalyzer.analyze(lines,rules:rules);
          final plan=EstimateMaterialAnalyzer.automaticPlan(scopes);
          expect(plan.rooms.toSet(),scenario.expectedRooms);
          expect(plan.slots.length,scenario.expectedSlots);
          final source=<String,dynamic>{'estimate_lines':lines,'trade_catalog':{'groups':sampleGroups(),'item_rules':rules}};
          for(final slot in plan.slots){
            final matches=orderVendorMatches(slot,source,vendors);
            expect(matches.where((m)=>m.exact),isNotEmpty,reason:'saved slot $slot');
            for(final match in matches.where((m)=>m.exact)){
              expect(match.vendors.length,expectedVendors(v),reason:'${match.code} / $slot');
              expect(match.vendors.every((e)=>e['status']=='승인'&&e['isDeleted']!=true),isTrue);
              expect(match.vendors.map((e)=>e['id']).toSet().length,match.vendors.length);
            }
          }
          for(final i in scenario.items.where((i)=>i.mode=='choose')){
            expect(scopes.where((s)=>s.code==i.code).every((s)=>s.status==MaterialScopeStatus.review),isTrue);
            expect(plan.slots.any((slot)=>i.materials.any((m)=>m.$1==slot['category']&&m.$2==slot['부위'])),isFalse);
          }
          final expenses=<Map<String,dynamic>>[
            for(final i in scenario.items.where((i)=>i.mode!='excluded'))
              {'category':TradeCatalog.defaults[i.trade]!.$2.first,'supply':60000*(v+1)},
          ];
          final margin=ProjectMargin.calculate(lines,expenses);
          final count=scenario.items.where((i)=>i.mode!='excluded').length;
          expect(margin.fold<num>(0,(sum,row)=>sum+row.customer),closeTo(count*100000*(v+1),0.000001));
          expect(margin.fold<num>(0,(sum,row)=>sum+row.execution),count*60000*(v+1));
          expect(margin.fold<num>(0,(sum,row)=>sum+row.margin),closeTo(count*40000*(v+1),0.000001));
          if(scenario.name=='안심서비스 공종 분리'){
            expect(margin.singleWhere((r)=>r.category=='공사준비').customer,closeTo(100000*(v+1),0.000001));
            expect(margin.singleWhere((r)=>r.category=='보험·안전관리비').customer,closeTo(100000*(v+1),0.000001));
          }
        });
      }
    }
  });
}
