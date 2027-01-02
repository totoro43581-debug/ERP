import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/service/project_settlement.dart';
import 'package:hoho/screen/project/widget/project_settlement_tab.dart';

Map<String,dynamic> fixture()=> {
  'contractSupply':1000000,'contractVat':100000,'contractTotal':1100000,
  'payments':[
    {'stage':'Deposit','supply':500000,'vat':50000,'total':550000,'checked':true},
    {'stage':'Start','supply':500000,'vat':50000,'total':550000,'checked':false},
    for(final stage in ['Mid1','Mid2','Final']){'stage':stage},
  ],
  'estimateSource':'snapshot',
  'estimateLines':[{'code':'01-011','group':'철거','amount':440000},{'code':'09-012','group':'거실욕실','amount':660000}],
  'tradeCatalog':{'groups':[{'code':'02','name':'철거','aliases':['철거']},{'code':'11','name':'욕실','aliases':['도기','거실욕실']}],
    'item_rules':{'09-012':{'tradeCode':'11'}}},
  'costGroups':[{'category':'철거','trade_code':'02','supply':200000},{'category':'철거','trade_code':'11','supply':300000}],
  'expenses':{'count':3,'supply':500000,'total':550000,'paidTotal':220000,'unpaidTotal':220000,'undatedTotal':110000,'undatedCount':1},
};

void main(){
  test('contract receipts expenses and trade profit reconcile without double counting',(){
    final s=ProjectSettlement(fixture());
    expect(s.validPlan,isTrue);
    expect(s.received,550000);expect(s.receivable,550000);
    expect(s.paid,220000);expect(s.unpaid,220000);expect(s.undated,110000);
    expect(s.cashBalance,330000);expect(s.margin,500000);expect(s.rate,50);
    expect(s.costTotalsValid,isTrue);
    expect(s.trades.singleWhere((t)=>t.label=='욕실').execution,300000);
    expect(s.contractDifference,closeTo(0,0.00001));
  });
  test('missing contract and mismatched payments never produce fake receipts or profit',(){
    final missing=ProjectSettlement(fixture()..remove('contractSupply'));
    expect(missing.margin,isNull);expect(missing.received,isNull);expect(missing.execution,500000);
    final mismatch=fixture();(mismatch['payments'] as List)[0]['total']=1;
    final s=ProjectSettlement(mismatch);
    expect(s.validPlan,isFalse);expect(s.receivable,isNull);expect(s.margin,500000);
  });
  testWidgets('settlement shows actual saved summaries and refreshes', (tester)async{
    var calls=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:ProjectSettlementTab(projectId:'p',loader:(_)async{calls++;return ProjectSettlement(fixture());})))));
    await tester.pumpAndSettle();
    expect(find.text('미수금'),findsOneWidget);
    expect(find.text('현재 마진'),findsOneWidget);
    expect(find.text('날짜 미확정'),findsOneWidget);
    await tester.tap(find.text('새로고침'));
    await tester.pumpAndSettle();expect(calls,2);
    expect(tester.takeException(),isNull);
  });
  testWidgets('test projects never display operational settlement totals',(tester) async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:ProjectSettlementTab(
      projectId:'test-p',loader:(_)async=>ProjectSettlement({'isTestProject':true}))))));
    await tester.pumpAndSettle();
    expect(find.text('테스트 프로젝트는 실제 정산 집계에서 제외됩니다.'),findsOneWidget);
    expect(find.text('현재 마진'),findsNothing);
    expect(tester.takeException(),isNull);
  });

  test('estimate trade margins remain available when contract differs',(){
    final d=fixture();
    d['contractSupply']=1095410;d['contractVat']=109540;d['contractTotal']=1204950;
    d['estimateLines']=[{'code':'01-011','group':'철거','amount':257100},{'code':'09-012','group':'거실욕실','amount':8944550}];
    final s=ProjectSettlement(d);
    expect(s.estimateGross,9201650);
    expect(s.estimateMatchesContract,isFalse);
    expect(s.canCalculateTradeMargin,isTrue);
    expect(s.trades.singleWhere((t)=>t.label=='철거').margin,closeTo(33727.272727,0.001));
    expect(s.estimateMargin,closeTo(7865136.363636,0.001));
    expect(ProjectSettlement(fixture()).estimateMatchesContract,isTrue);
    expect(s.margin,595410);
    expect(ProjectSettlement(d..remove('contractSupply')).canCalculateTradeMargin,isTrue);
    expect(ProjectSettlement(d..['costGroups']=[]).canCalculateTradeMargin,isFalse);
  });

  testWidgets('mismatched totals still show estimate and contract margins separately',(tester)async{
    final d=fixture();
    d['contractSupply']=100;d['contractVat']=10;d['contractTotal']=110;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:ProjectSettlementTab(projectId:'p',loader:(_)async=>ProjectSettlement(d))))));
    await tester.pumpAndSettle();
    expect(find.text('견적 기준 합계'),findsOneWidget);
    expect(find.text('계약 기준 합계'),findsOneWidget);
    expect(find.text('견적과 계약금액 차이 · 공종별 마진은 견적 기준이며 실제 계약 이익은 상단에 별도 표시합니다.'),findsOneWidget);
    expect(find.text('미산정'),findsNothing);
    expect(tester.takeException(),isNull);
  });

  test('margin is positive when customer price exceeds execution and negative for loss',(){
    const over=SettlementTrade('철거',257100*10/11,500000);
    expect(over.margin,closeTo(-266272.727273,0.001));
    expect(over.displayMarginRate,closeTo(-113.924543,0.001));
    const under=SettlementTrade('도배',100,70);
    expect(under.margin,30);
    expect(under.displayMarginRate,30);
    const actual=SettlementTrade('철거',2650818.182,500000);
    expect(actual.margin,closeTo(2150818.182,0.001));
    expect(actual.displayMarginRate,closeTo(81.1379,0.01));
    const unpriced=SettlementTrade('목공',0,100);
    expect(unpriced.margin,-100);
    expect(unpriced.displayMarginRate,isNull);
    final s=ProjectSettlement(fixture());
    expect(s.contractDisplayMarginRate,50);
    expect(s.estimateDisplayMarginRate,50);
    expect(s.margin,500000);
    expect(s.rate,50);
  });

  test('unregistered execution displays zero margin rate without changing profit amount',(){
    const unregistered=SettlementTrade('도배',100,0);
    expect(unregistered.displayMarginRate,0);
    expect(unregistered.margin,100);
    expect(unregistered.rate,100);
    final d=fixture();
    d['costGroups']=[];
    d['expenses']={'count':0,'supply':0,'total':0,'paidTotal':0,'unpaidTotal':0,'undatedTotal':0};
    final s=ProjectSettlement(d);
    expect(s.canCalculateTradeMargin,isTrue);
    expect(s.trades.every((r)=>r.displayMarginRate==0),isTrue);
    expect(s.estimateDisplayMarginRate,0);
    expect(s.contractDisplayMarginRate,0);
    expect(s.rate,100);
  });
  testWidgets('zero execution does not show minus 100 percent in comparison table',(tester)async{
    final d=fixture();
    d['costGroups']=[{'category':'철거','trade_code':'02','supply':500000}];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:ProjectSettlementTab(projectId:'p',loader:(_)async=>ProjectSettlement(d))))));
    await tester.pumpAndSettle();
    expect(find.text('마진율'),findsNWidgets(2));
    expect(find.text('마진'),findsOneWidget);
    expect(find.text('차이율'),findsNothing);
    expect(find.text('0.00%'),findsOneWidget);
    expect(find.text('-100.00%'),findsNothing);
    expect(tester.takeException(),isNull);
  });

}
