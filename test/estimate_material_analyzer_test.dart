import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:hoho/screen/setting/widget/trade_item_rules_panel.dart';
import 'package:hoho/screen/setting/trade_management_screen.dart';
import 'package:hoho/service/estimate_material_analyzer.dart';
import 'package:hoho/service/trade_catalog.dart';
import 'package:hoho/screen/setting/vendor_register_screen_web.dart';
import 'package:hoho/service/project_margin.dart';
import 'package:hoho/screen/project/widget/project_schedule_tab.dart';

void main() {
  List<MaterialScope> analyze(String group,String name,{bool excluded=false}) =>
    EstimateMaterialAnalyzer.analyze([{'code':'1','group':group,'name':name,'isExcluded':excluded}]);
  test('entry door suggests entrance',(){
    final s=analyze('중문','비대칭 양개 도어').single;
    expect(s.spaces,['현관']);
    expect(s.status,MaterialScopeStatus.suggested);
  });
  test('area based wallpaper requires review',(){
    final s=analyze('도배','24~29평').single;
    expect(s.spaces,isEmpty);
    expect(s.status,MaterialScopeStatus.review);
  });
  test('excluded items and demolition do not create selections',(){
    expect(analyze('중문','도어',excluded:true).single.status,MaterialScopeStatus.excluded);
    expect(analyze('바닥철거','강마루').single.status,MaterialScopeStatus.excluded);
  });
  test('combined tile scope requires confirmation for both locations',(){
    final s=analyze('주방/현관타일','24평미만');
    expect(s.map((x)=>x.spaces.single),['주방','현관']);
    expect(s.every((x)=>x.status==MaterialScopeStatus.review),isTrue);
  });
  test('explicit rooms are derived without inventing bedrooms or bathrooms',(){
    final scopes=EstimateMaterialAnalyzer.analyze([
      {'group':'거실욕실','name':'양변기'},
      {'group':'도배','name':'안방 및 방2'},
      {'group':'중문','name':'중문'},
      {'group':'안방욕실','name':'타일','isExcluded':true},
      {'group':'바닥','name':'32평'},
    ]);
    final plan=EstimateMaterialAnalyzer.automaticPlan(scopes);
    expect(plan.rooms.toSet(),{'거실 욕실','안방','방2','현관'});
    expect(plan.rooms, isNot(contains('안방 욕실')));
    expect(plan.rooms, isNot(contains('방1')));
    expect(EstimateMaterialAnalyzer.namedSpaces('침실3개 도배'),isEmpty);
    expect(plan.slots.any((s)=>s['category']=='바닥재'),isFalse);
  });
  test('shoe cabinet, wardrobe and kitchen belong to furniture',(){
    expect(analyze('가구','신발장').single.category,'가구');
    expect(analyze('가구','신발장').single.spaces,['현관']);
    expect(analyze('가구','붙박이장').single.spaces,isEmpty);
    expect(analyze('가구','안방 붙박이장').single.spaces,['안방']);
    final kitchen=analyze('주방가구(현장 미팅 이후 변동될 수 있습니다)','후드').single;
    expect(kitchen.category,'가구');
    expect(kitchen.spaces,['주방']);
    expect(materialCategory('주방'),'가구');
  });
  test('saved item rules override defaults by stable code and do not revive excluded lines',(){
    final rules={
      '07-003':{'mode':'fixed','rooms':['드레스룸'],'category':'가구','part':'수납장'},
      '07-001':{'mode':'choose','rooms':[],'category':'가구','part':'붙박이장'},
      '08-001':{'mode':'none','rooms':[],'category':'','part':''},
      '01-003':{'mode':'fixed','rooms':['거실'],'category':'','part':''},
    };
    final scopes=EstimateMaterialAnalyzer.analyze([
      {'code':'07-003','group':'가구','name':'신발장'},
      {'code':'07-001','group':'가구','name':'붙박이장'},
      {'code':'08-001','group':'주방가구','name':'EP마감'},
      {'code':'01-003','group':'철거','name':'거실확장'},
      {'code':'07-003','group':'가구','name':'신발장','isExcluded':true},
    ],rules:rules);
    final plan=EstimateMaterialAnalyzer.automaticPlan(scopes);
    expect(plan.rooms.toSet(),{'드레스룸','거실'});
    expect(plan.slots,[{'공간':'드레스룸','category':'가구','부위':'수납장'}]);
    expect(scopes[1].status,MaterialScopeStatus.review);
    expect(scopes[2].status,MaterialScopeStatus.excluded);
    expect(scopes.last.status,MaterialScopeStatus.excluded);
  });
  test('explicit room remains review when administrator requests site selection',(){
    final scopes=EstimateMaterialAnalyzer.analyze([
      {'code':'07-001','group':'가구','name':'안방 붙박이장'},
    ],rules:{'07-001':{'mode':'choose','rooms':[],'category':'가구','part':'붙박이장'}});
    expect(scopes.single.status,MaterialScopeStatus.review);
    expect(EstimateMaterialAnalyzer.automaticPlan(scopes).slots,isEmpty);
  });
  testWidgets('item rule table searches grouped items and edits cabinet space',(tester) async{
    tester.view.physicalSize=const Size(1100,900);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rules=<String,dynamic>{};
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(
      child:StatefulBuilder(builder:(context,update)=>TradeItemRulesPanel(
        groups:const ['가구'],rules:rules,materialCategories:const ['가구','주방'],enabled:true,
        onChanged:(codes,rule)=>update((){for(final code in codes){if(rule==null){rules.remove(code);}else{rules[code]=rule;}}}),
      )),
    ))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first,'붙박이장');
    await tester.pumpAndSettle();
    expect(find.text('신발장'),findsNothing);
    await tester.tap(find.byKey(const ValueKey('trade-item:07-001')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('item-space')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile,'안방'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'선택 완료'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'적용'));
    await tester.pumpAndSettle();
    expect(rules['07-001'],{'mode':'fixed','rooms':['안방'],'category':'가구','part':'붙박이장'});
    expect(find.text('안방'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.tap(find.byKey(const ValueKey('trade-item:07-001')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('자동 기본값'));
    await tester.pumpAndSettle();
    expect(rules,isEmpty);
  });
  test('split item ownership preserves automatic material classification and legacy totals',(){
    final before=TradeCatalog.itemRules;
    addTearDown(()=>TradeCatalog.itemRules=before);
    TradeCatalog.itemRules={
      '23-002':{'mode':'auto','rooms':[],'category':'','part':'','tradeCode':'01'},
      '23-004':{'mode':'auto','rooms':[],'category':'','part':'','tradeCode':'22'},
      '07-003':{'mode':'auto','rooms':[],'category':'','part':'','tradeCode':'16'},
    };
    final rows=ProjectMargin.calculate([
      {'group':'안심서비스','code':'23-002','amount':11000},
      {'group':'안심서비스','code':'23-004','amount':22000},
    ],[]);
    expect(rows.map((r)=>r.category),['공사준비','보험·안전관리비']);
    expect(rows.map((r)=>r.customer),[10000,20000]);
    expect(EstimateMaterialAnalyzer.analyze([{'code':'07-003','group':'가구','name':'신발장'}],rules:TradeCatalog.itemRules).single.spaces,['현관']);
    expect(TradeCatalog.estimateCodeFor('07-001','가구'),'16');
  });
  testWidgets('single item list edits individual trade ownership and retains vendor changes',(tester) async{
    tester.view.physicalSize=const Size(1400,1000);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var saves=0;
    Map<String,dynamic>? savedRules;
    List<Map<String,dynamic>>? savedRows;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:TradeManagementScreen(
      loadData:() async=>(rows:<Map<String,dynamic>>[
          {'code':'01','name':'공사준비','aliases':['보양'],'active':true},
          {'code':'22','name':'보험·안전관리비','aliases':['안전관리비'],'active':true},
          {'code':'16','name':'가구','aliases':['가구','주방가구(현장 미팅 이후 변동될 수 있습니다)','가구시공'],'active':true},
        ],revision:3,rules:<String,dynamic>{},materialCategories:['가구'],vendorCategories:['가구','가구시공','안전관리비','보양']),
      saveData:(revision,rows,rules) async{
        expect(revision,3);
        saves++;
        savedRules=Map<String,dynamic>.from(rules);
        savedRows=rows.map((r)=>{...r,'aliases':List<String>.from(r['aliases'] as List)}).toList();
        return 4;
      },
    ))));
    await tester.pumpAndSettle();
    final search=find.byKey(const ValueKey('trade-item-search'));
    expect(find.byType(TradeItemRulesPanel),findsOneWidget);
    await tester.enterText(search,'23-002');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('trade-item:23-002')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'적용'));
    await tester.pumpAndSettle();
    await tester.enterText(search,'23-004');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('trade-item:23-004')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'적용'));
    await tester.pumpAndSettle();
    await tester.enterText(search,'');
    await tester.tap(find.text('01  공사준비'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('trade-item:23-002')),findsOneWidget);
    expect(find.byKey(const ValueKey('trade-item:23-004')),findsNothing);
    await tester.tap(find.text('22  보험·안전관리비'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('trade-item:23-004')),findsOneWidget);
    await tester.tap(find.text('16  가구'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton,'업체 분류'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ 신규'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of:find.byType(AlertDialog),matching:find.byType(TextField)).last,'가구제작');
    await tester.tap(find.widgetWithText(FilledButton,'추가'));
    await tester.pumpAndSettle();
    expect(find.text('가구제작'),findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton,'닫기'));
    await tester.pumpAndSettle();
    tester.view.physicalSize=const Size(660,900);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(saves,0);
    await tester.tap(find.widgetWithText(FilledButton,'저장'));
    await tester.pumpAndSettle();
    expect(saves,1);
    expect(savedRules?['23-002']['tradeCode'],'01');
    expect(savedRules?['23-004']['tradeCode'],'22');
    expect(savedRows?.last['aliases'],contains('가구제작'));
    expect(tester.takeException(),isNull);
  });
  testWidgets('single dialog edits vendor, space, material and part with existing rules preserved',(tester) async{
    tester.view.physicalSize=const Size(1100,900);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original=<String,dynamic>{
      'mode':'fixed','rooms':['현관'],'category':'가구','part':'신발장',
      'tradeCode':'16','workVendorCategory':'가구','workVendorId':'work-1',
      'supplyVendorCategory':'일반가구','supplyVendorId':'supply-1',
    };
    final rules=<String,dynamic>{'07-003':Map<String,dynamic>.from(original)};
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(
      child:StatefulBuilder(builder:(context,refresh)=>TradeItemRulesPanel(
        groups:const ['가구'],rules:rules,materialCategories:const ['가구'],enabled:true,
        tradeRows:const [{'code':'16','name':'가구','aliases':['가구','일반가구'],'active':true}],
        vendorCategories:const ['가구','일반가구'],
        approvedVendors:const [
          {'id':'work-1','name':'시공 업체','category':'가구'},
          {'id':'supply-1','name':'자재 업체','category':'일반가구'},
        ],
        onChanged:(codes,rule)=>refresh((){for(final code in codes){rules[code]=rule;}}),
      )),
    ))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('trade-item-search')),'07-003');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('trade-item:07-003')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('item-trade-code')),findsOneWidget);
    final dialog=find.byType(AlertDialog);
    expect(find.descendant(of:dialog,matching:find.text('견적 분류')),findsOneWidget);
    expect(find.descendant(of:dialog,matching:find.text('협력업체')),findsOneWidget);
    expect(find.descendant(of:dialog,matching:find.text('공간')),findsOneWidget);
    expect(find.descendant(of:dialog,matching:find.text('마감재')),findsOneWidget);
    expect(find.descendant(of:dialog,matching:find.text('부위')),findsOneWidget);
    expect(find.text('자재 공급업체 별도 연결'),findsNothing);
    expect(find.text('견적 규격 · 기본 단가'),findsNothing);
    await tester.tap(find.byKey(const ValueKey('item-vendor')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile,'시공 업체'));
    await tester.tap(find.widgetWithText(CheckboxListTile,'자재 업체'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'선택 완료'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'적용'));
    await tester.pumpAndSettle();
    expect(rules['07-003'],{
      'mode':'fixed','rooms':['현관'],'category':'가구','part':'신발장',
      'tradeCode':'16','vendorIds':['work-1','supply-1'],
    });
    expect(find.text('시공 업체'),findsNothing);
    expect(find.text('자재 업체'),findsNothing);
    final vendorButton=find.byKey(const ValueKey('trade-vendors:07-003'));
    expect(find.descendant(of:vendorButton,matching:find.text('업체보기')),findsOneWidget);
    await tester.tap(vendorButton);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog),findsOneWidget);
    expect(find.text('연결된 협력업체 2곳'),findsOneWidget);
    expect(find.text('시공 업체'),findsOneWidget);
    expect(find.text('자재 업체'),findsOneWidget);
    expect(find.byKey(const ValueKey('item-vendor')),findsNothing);
    await tester.tap(find.widgetWithText(TextButton,'닫기'));
    await tester.pumpAndSettle();
    expect(rules['07-003']['vendorIds'],['work-1','supply-1']);
    await tester.tap(find.byKey(const ValueKey('trade-item:07-003')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('item-vendor')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('item-space')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile,'안방'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'선택 완료'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'적용'));
    await tester.pumpAndSettle();
    expect(rules['07-003']['rooms'],['현관','안방']);
    expect(rules['07-003']['vendorIds'],['work-1','supply-1']);
    await tester.tap(find.byKey(const ValueKey('trade-item:07-003')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('item-material')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(CheckboxListTile,'필름'));
    await tester.tap(find.widgetWithText(CheckboxListTile,'필름'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'선택 완료'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('item-part:필름')));
    await tester.tap(find.byKey(const ValueKey('item-part:필름')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile,'문틀'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'선택 완료'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'적용'));
    await tester.pumpAndSettle();
    expect(rules['07-003']['materials'],[{'category':'가구','part':'신발장'},{'category':'필름','part':'문틀'}]);
    final plan=EstimateMaterialAnalyzer.automaticPlan(EstimateMaterialAnalyzer.analyze([
      {'code':'07-003','group':'가구','name':'신발장'}
    ],rules:rules));
    expect(plan.rooms,['현관','안방']);
    expect(plan.slots.length,4);
    expect(plan.slots,contains(equals({'공간':'안방','category':'필름','부위':'문틀'})));
    expect(tester.takeException(),isNull);
  });
  test('vendor screening is exact, distinct by id, and ignores legacy preferred vendors',(){
    final vendors=<Map<String,dynamic>>[
      {'id':'a','name':'가구 A','category':'가구','status':'승인'},
      {'id':'b','name':'가구 B','category':'가구','status':'승인'},
      {'id':'c','name':'목자재 A','category':'목자재','status':'승인'},
      {'id':'d','name':'삭제','category':'가구','isDeleted':true},
      {'id':'e','name':'대기','category':'가구','status':'미승인'},
    ];
    final work=TradeCatalog.vendorCandidates(vendors,'가구');
    expect(work.map((v)=>v['id']),['a','b']);
    expect(TradeCatalog.vendorCandidates(vendors,'목자재').single['id'],'c');
    expect(TradeCatalog.vendorCandidates(vendors,''),isEmpty);
    final catalog={'16':('가구',['가구','일반가구']),'05':('목공',['목자재'])};
    final categories=TradeCatalog.vendorCategoriesForTrade('16',catalog:catalog,inactiveCodes:{});
    expect(TradeCatalog.vendorsInCategories(vendors,categories).map((v)=>v['id']),['a','b']);
    expect(TradeCatalog.vendorCategoriesForTrade('16',catalog:catalog,inactiveCodes:{'16'}),isEmpty);
    expect(TradeCatalog.vendorCategoriesForTrade(null,catalog:catalog),isEmpty);
    final rules={'07-003':{'workVendorCategory':'가구','workVendorId':'b','supplyVendorCategory':'목자재'}};
    expect(TradeCatalog.itemVendorRule('07-003',supply:false,rules:rules),(category:'가구',));
    expect(TradeCatalog.itemVendorRule('07-003',supply:true,rules:rules),(category:'목자재',));
    expect(TradeCatalog.linkedVendorId('07-003',rules:rules),'');
    expect(TradeCatalog.linkedVendorId('07-003',rules:{'07-003':{'vendorLinked':true,'workVendorId':'b'}}),'b');
    expect(TradeCatalog.restrictLinkedVendor(work,'b').single['id'],'b');
    expect(TradeCatalog.restrictLinkedVendor(work,'missing'),isEmpty);
    expect(TradeCatalog.linkedVendorIds('07-003',rules:{'07-003':{'vendorIds':['a','b']}}),['a','b']);
    expect(TradeCatalog.restrictLinkedVendors(work,['a','b']).length,2);
    expect(TradeCatalog.restrictLinkedVendors(work,['b','missing']).single['id'],'b');
  });
  testWidgets('one vendor still requires explicit choice; cancel and unassigned are distinct',(tester) async{
    Map<String,dynamic>? result;
    var completed=false;
    final choices=<Map<String,dynamic>>[{'id':'only','name':'목자재 업체','category':'목자재'}];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(context)=>TextButton(
      onPressed:()async{
        completed=false;
        result=await showScheduleVendorChoice(context,'목공','목자재',choices);
        completed=true;
      },child:const Text('열기'),
    )))));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(completed,isFalse);
    expect(find.byKey(const ValueKey('schedule-vendor:only')),findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(completed,isTrue);
    expect(result,isNull);
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(completed,isFalse);
    await tester.tap(find.byKey(const ValueKey('schedule-vendor:only')));
    await tester.pumpAndSettle();
    expect(result?['id'],'only');
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('업체 없이 등록'));
    await tester.pumpAndSettle();
    expect(result,isEmpty);
    choices.clear();
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(completed,isFalse);
    expect(find.text('선택 가능한 협력업체가 없습니다.'),findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(result,isNull);
  });
  testWidgets('vendor registration filters searchable selections, saves multi-trade scope and restores it',(tester) async{
    final oldGroups=TradeCatalog.groups,oldRules=TradeCatalog.itemRules,oldInactive=TradeCatalog.inactive;
    addTearDown(()=>TradeCatalog.groups=oldGroups);
    addTearDown(()=>TradeCatalog.itemRules=oldRules);
    addTearDown(()=>TradeCatalog.inactive=oldInactive);
    TradeCatalog.groups=TradeCatalog.defaults;
    TradeCatalog.itemRules={};TradeCatalog.inactive={};
    final draft=VendorScopeDraft.fromData({'category':'철거'});
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(ctx,refresh)=>
      VendorScopeFields(draft:draft,onChanged:()=>refresh((){}))))));
    expect(draft.trades,{'02'});
    await tester.tap(find.byKey(const ValueKey('vendor-field:공종')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('vendor-search:공종')),'가구');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('vendor-option:공종:02')),findsNothing);
    await tester.tap(find.byKey(const ValueKey('vendor-option:공종:16')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('선택 완료'));
    await tester.pumpAndSettle();
    expect(draft.trades,{'02','16'});
    expect(draft.validationError,isNotNull);
    await tester.tap(find.byKey(const ValueKey('vendor-field:세부 분류')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('vendor-search:세부 분류')),'가구');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('vendor-option:세부 분류:가구')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('선택 완료'));
    await tester.pumpAndSettle();
    expect(draft.validationError,isNull);
    await tester.tap(find.byKey(const ValueKey('vendor-field:시공 품목')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('vendor-search:시공 품목')),'07-003');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('vendor-option:시공 품목:07-003')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('선택 완료'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('vendor-field:마감재')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('vendor-search:마감재')),'가구');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('vendor-option:마감재:가구')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('선택 완료'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('vendor-field:부위')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('vendor-search:부위')),'신발장');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('vendor-option:부위:["가구","신발장"]')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('선택 완료'));
    await tester.pumpAndSettle();
    final saved=draft.toData();
    expect(saved['category'],'철거');
    expect(saved['vendorCategories'],['철거','가구']);
    expect(saved['estimateItemCodes'],['07-003']);
    expect(saved['materialCapabilities'],[{'category':'가구','part':'신발장'}]);
    expect(VendorScopeDraft.fromData(saved).toData(),saved);
    final categoryOnly=VendorScopeDraft.fromData({
      ...saved,'materialCapabilities':[{'category':'가구','part':'신발장'},{'category':'필름','part':''}],
    });
    expect(categoryOnly.toData()['materialCapabilities'],[
      {'category':'가구','part':'신발장'},{'category':'필름','part':''},
    ]);
    expect(tester.takeException(),isNull);
  });
  test('multi-category vendor candidates respect item and material capabilities and preserve legacy vendor',(){
    final vendors=<Map<String,dynamic>>[
      {'id':'a','name':'복합','category':'철거','vendorCategories':['철거','가구'],
        'estimateItemCodes':['07-003'],'materialCapabilities':[{'category':'가구','part':'신발장'}]},
      {'id':'b','name':'기존','category':'가구'},
    ];
    final found=TradeCatalog.vendorsInCategories(vendors,['가구']);
    expect(found.length,2);
    expect(found.firstWhere((v)=>v['id']=='a')['category'],'가구');
    expect(TradeCatalog.vendorsForItems(found,['07-001']).single['id'],'b');
    expect(TradeCatalog.vendorsForMaterial(found,'가구','붙박이장').single['id'],'b');
    expect(TradeCatalog.vendorsForMaterial(TradeCatalog.vendorsForItems(found,['07-003']),'가구','신발장').length,2);
  });
  test('unknown trade remains visible for review',(){
    expect(analyze('신규 공정','품목').single.status,MaterialScopeStatus.review);
  });
}
