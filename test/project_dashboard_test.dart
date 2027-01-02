import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/service/project_dashboard.dart';
import 'package:hoho/screen/project/widget/project_dashboard_tab.dart';
import 'package:hoho/screen/project/widget/project_amount_card.dart';

Map<String,dynamic> fixture()=> {
  'status':'construct','isTestProject':false,
  'finance':{'contractSupply':100,'contractVat':10,'contractTotal':110,'payments':[
    {'stage':'Deposit','supply':100,'vat':10,'total':110,'checked':true},
    for(final k in ['Start','Mid1','Mid2','Final']){'stage':k}],
    'estimateSource':'linked','excludedTestCount':2,
    'expenses':{'count':1,'supply':50,'total':55,'paidTotal':0,'unpaidTotal':55,'undatedTotal':0}},
  'operations':{'schedule':{'count':7,'assigned':0,'testAssigned':3,'needsVendor':4},
    'material':{'revision':1,'rooms':9,'selectedRows':2,'configuredScopes':0},
    'orders':{'count':0,'linkedItems':0,'linkedExpenses':0,'testCount':0},
    'site':{'photos':1,'memos':1}},
};

void main(){
  test('live dashboard shares settlement totals and distinguishes missing sections',(){
    final d=ProjectDashboard(fixture());
    expect(d.finance.received,110);expect(d.finance.margin,50);expect(d.finance.excludedTestCount,2);
    expect(d.count('schedule','testAssigned'),3);
    expect(d.count('material','selectedRows'),2);
    final restricted=ProjectDashboard(fixture()..remove('operations'));
    expect(restricted.hasOperations,isFalse);expect(restricted.count('site','photos'),isNull);
  });
  testWidgets('dashboard opens popup without leaving and refreshes',(tester)async{
    var calls=0;String? section;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:ProjectDashboardTab(projectId:'p',detailLoader:(_,s,__)async{section=s;return {'finance':fixture()['finance']};},loader:(_)async{calls++;return ProjectDashboard(fixture());})))));
    await tester.pumpAndSettle();
    expect(find.text('프로젝트 종합현황'),findsOneWidget);
    expect(find.text('테스트 지출 2건 제외'),findsOneWidget);
    await tester.tap(find.text('상세 보기').first);
    await tester.pumpAndSettle();
    expect(section,'contract');
    expect(find.text('계약 및 수금 상세'),findsOneWidget);
    await tester.tap(find.text('닫기'));await tester.pumpAndSettle();
    expect(find.text('프로젝트 종합현황'),findsOneWidget);
    await tester.tap(find.text('새로고침'));await tester.pumpAndSettle();
    expect(calls,2);expect(tester.takeException(),isNull);
  });
  testWidgets('amount card never invents a default amount',(tester)async{
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:ProjectAmountCard(projectData:{}))));
    expect(find.text('계약금액 확인 필요'),findsOneWidget);
    expect(find.text('1,500,000원'),findsNothing);
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:ProjectAmountCard(projectData:{'payTotalSupply':100,'payTotalVat':10,'payTotalSum':110}))));
    expect(find.text('110원'),findsOneWidget);
  });
}
