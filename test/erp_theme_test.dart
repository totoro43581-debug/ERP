import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoho/widget/ui/erp_theme.dart';
import 'package:hoho/widget/ui/ui_tokens.dart';
import 'package:hoho/widget/web_common_button.dart';
import 'package:hoho/widget/web_common_dialog.dart';

void main(){
  test('ERP theme keeps the shared palette and compact controls',(){
    final theme=buildErpTheme();
    expect(theme.colorScheme.primary,UiTokens.primary);
    expect(theme.colorScheme.onSurface,UiTokens.text);
    expect(theme.colorScheme.error,UiTokens.danger);
    expect(theme.dialogTheme.backgroundColor,Colors.white);
    expect(theme.cardTheme.elevation,0);
    expect(theme.textTheme.bodyMedium?.fontFamily,'Pretendard');
    expect(theme.filledButtonTheme.style?.minimumSize?.resolve({}),const Size(0,32));
  });
  testWidgets('themed compact form and existing dialog actions still work',(tester) async{
    var applied=0;
    await tester.pumpWidget(MaterialApp(theme:buildErpTheme(),home:Scaffold(body:Builder(builder:(context)=>Center(
      child:SizedBox(width:320,child:Column(mainAxisSize:MainAxisSize.min,children:[
        const TextField(decoration:InputDecoration(labelText:'품목 검색')),
        const SizedBox(height:8),
        const WebCommonButton(text:'등록 불가',onPressed:null,type:WebButtonType.register),
        FilledButton(onPressed:()=>WebCommonDialog.show<void>(
          context:context,title:'품목 설정',
          content:const TextField(decoration:InputDecoration(labelText:'공종')),
          onOk:(){applied++;Navigator.pop(context);},
        ),child:const Text('설정')),
      ])),
    )))));
    await tester.enterText(find.byType(TextField),'가구');
    await tester.tap(find.text('등록 불가'));
    await tester.tap(find.text('설정'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog),findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(applied,0);
    await tester.tap(find.text('설정'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('적용'));
    await tester.pumpAndSettle();
    expect(applied,1);
    expect(find.byType(AlertDialog),findsNothing);
    expect(tester.takeException(),isNull);
  });
}
