import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/project/widget/expense_input_row.dart';
import 'package:hoho/service/project_margin.dart';
import 'package:hoho/service/trade_catalog.dart';

void main(){
  test('multi trade vendor offers each registered category and retains chosen scope',(){
    final choices=expenseVendorOptions([
      {'id':'v','name':'복합업체','categories':['철거','도기','철거']},
      {'id':'w','name':'기타업체','categories':['필름']},
    ]);
    expect(choices.length,3);
    final draft=ExpenseDraft()..selectVendor(choices.firstWhere((v)=>v.id=='v'&&v.category=='도기'));
    expect(draft.vendorId,'v');
    expect(draft.category,'도기');
    expect(draft.orderId,isEmpty);
  });
  test('linking order never invents expense amount or payment date',(){
    final draft=ExpenseDraft()..linkOrder({'id':'o','vendorId':'v','vendorName':'욕실업체','vendorCategory':'도기','room':'거실 욕실','part':'양변기','itemName':'양변기'});
    expect(draft.orderId,'o');
    expect(draft.category,'도기');
    expect(draft.supply,isEmpty);
    expect(draft.date,isNull);
    expect(draft.isEmpty,isFalse);
    draft.unlinkOrder();
    expect(draft.vendorId,'v');
    expect(draft.orderId,isEmpty);
  });
  test('margin prefers saved trade code and preserves legacy expense fallback',(){
    final before=TradeCatalog.groups;
    addTearDown(()=>TradeCatalog.groups=before);
    TradeCatalog.groups=TradeCatalog.defaults;
    final rows=ProjectMargin.calculate([],[
      {'category':'철거','trade_code':'11','trade_name':'욕실','supply':100},
      {'category':'철거','supply':70},
    ]);
    expect(rows.singleWhere((r)=>r.category=='욕실').execution,100);
    expect(rows.singleWhere((r)=>r.category=='철거').execution,70);
    expect(rows.fold<num>(0,(sum,r)=>sum+r.execution),170);
  });
  test('expense comparison uses execution minus customer',(){
    const row=ProjectMarginRow('철거',100,150);
    expect(row.executionDifference,50);
    expect(row.executionDifferenceRate,50);
    expect(row.margin,-50);
    expect(const ProjectMarginRow('목공',0,150).executionDifferenceRate,isNull);
  });

  test('unregistered execution displays zero percent consistently',(){
    expect(const ProjectMarginRow('도배',100,0).executionDifferenceRate,0);
    expect(ProjectMargin.executionRate(100,70),-30);
    expect(ProjectMargin.executionRate(100,150),50);
    expect(ProjectMargin.executionRate(0,150),isNull);
    expect(ProjectMargin.executionRate(0,0),isNull);
    expect(ProjectMargin.executionRate(null,0),isNull);
    expect(ProjectMargin.executionRate(100,null),isNull);
  });

}
