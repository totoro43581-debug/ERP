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
}
