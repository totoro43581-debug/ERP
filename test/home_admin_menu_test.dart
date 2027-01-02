import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/screen/home/home_screen_web.dart';
import 'package:hoho/widget/ui/erp_theme.dart';

void main(){
  testWidgets('admin menu tiles paint above decorated sidebar and retain selection and navigation',(tester) async{
    var selected='trades';
    await tester.pumpWidget(MaterialApp(theme:buildErpTheme(),home:Scaffold(body:Align(
      alignment:Alignment.topLeft,
      child:Container(
        width:184,
        decoration:const BoxDecoration(color:Colors.white,
          border:Border(right:BorderSide(color:Color(0xFFDDE5E3)))),
        child:StatefulBuilder(builder:(context,refresh)=>ListView(children:[
          HomeAdminMenuTile(icon:Icons.category_outlined,label:'항목관리',
            selected:selected=='trades',onTap:()=>refresh(()=>selected='trades')),
          HomeAdminMenuTile(icon:Icons.inventory_2_outlined,label:'자재관리',
            selected:selected=='materials',onTap:()=>refresh(()=>selected='materials')),
        ])),
      ),
    ))));
    expect(tester.takeException(),isNull);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'항목관리')).selected,isTrue);
    await tester.tap(find.text('자재관리'));
    await tester.pumpAndSettle();
    expect(selected,'materials');
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'자재관리')).selected,isTrue);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'항목관리')).selected,isFalse);
    expect(tester.takeException(),isNull);
    await tester.tap(find.text('항목관리'));
    await tester.pumpAndSettle();
    expect(selected,'trades');
    expect(tester.takeException(),isNull);
  });
  testWidgets('master data folder nests vendors and materials without changing access',(tester) async{
    var expanded=true,isAdmin=true,selected='trades';
    await tester.pumpWidget(MaterialApp(theme:buildErpTheme(),home:Scaffold(body:Align(
      alignment:Alignment.topLeft,child:SizedBox(width:168,child:StatefulBuilder(builder:(context,refresh)=>Column(children:[
        HomeItemManagementMenu(isAdmin:isAdmin,expanded:expanded,selectedRoute:selected,
          onToggle:()=>refresh(()=>expanded=!expanded),
          onOpen:(route)=>refresh(()=>selected=route)),
        TextButton(onPressed:()=>refresh(()=>isAdmin=false),child:const Text('일반 사용자')),
      ]))),
    ))));
    await tester.tap(find.text('업체관리'));
    await tester.pumpAndSettle();
    expect(selected,'vendors');
    await tester.tap(find.text('자재관리'));
    await tester.pumpAndSettle();
    expect(selected,'materials');
    await tester.tap(find.byKey(const ValueKey('item-management-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('업체관리'),findsNothing);
    expect(find.text('자재관리'),findsNothing);
    await tester.tap(find.byKey(const ValueKey('item-management-parent')));
    await tester.pumpAndSettle();
    expect(selected,'trades');
    await tester.tap(find.byKey(const ValueKey('item-management-toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('일반 사용자'));
    await tester.pumpAndSettle();
    expect(find.text('업체관리'),findsOneWidget);
    expect(find.text('자재관리'),findsNothing);
    await tester.tap(find.text('업체관리'));
    await tester.pumpAndSettle();
    expect(selected,'vendors');
    expect(tester.takeException(),isNull);
  });

}
