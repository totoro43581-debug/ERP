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

  test('mismatched contract and estimate cannot calculate trade margins',(){
    final d=fixture();
    d['contractSupply']=1095410;d['contractVat']=109540;d['contractTotal']=1204950;
    d['estimateLines']=[{'code':'01-011','group':'철거','amount':257100},{'code':'09-012','group':'거실욕실','amount':8944550}];
    final s=ProjectSettlement(d);
    expect(s.estimateGross,9201650);
    expect(s.canCalculateTradeMargin,isFalse);
    expect(ProjectSettlement(fixture()).canCalculateTradeMargin,isTrue);
    expect(s.margin,595410);
  });

}
