import 'dart:async';
import 'package:flutter/material.dart';
import '../../service/material_repository.dart';
import 'material_editor.dart';
import 'material_excel_import.dart';
import '../project/widget/material_product_picker.dart';

class MaterialManagementScreen extends StatefulWidget {
  const MaterialManagementScreen({super.key});
  @override
  State<MaterialManagementScreen> createState() => _MaterialManagementScreenState();
}

class _MaterialManagementScreenState extends State<MaterialManagementScreen> {
  String category = '도배지';
  String manufacturer = '전체';
  String sort = '제조사순';
  final categories = ['전체','도배지','바닥재','필름','타일','중문','가구','주방','욕실','조명','기타'];
  static const protectedCategories = ['전체','도배지','바닥재','필름','타일','중문','가구','주방','욕실','조명','기타','거실 욕실','안방 욕실'];
  bool canAdd=false;
  bool deleting=false;
  Future<void> deleteCategory(String name) async {
    if(!canAdd||deleting||protectedCategories.contains(name))return;
    deleting=true;
    try {
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
        title:const Text('카테고리 삭제',style:TextStyle(fontSize:16)),
        content:Text('$name 카테고리를 삭제하시겠습니까? 등록 제품이 있으면 삭제할 수 없습니다.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('삭제'))]));
      if(!mounted||ok!=true)return;
      await MaterialRepository().deleteCategory(name);
      if(mounted)await reload();
    } catch(e) {
      if(mounted)await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('삭제 실패'),content:const Text('등록 제품이 있거나 삭제 권한이 없습니다. 목록을 확인해 주세요.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('확인'))]));
    } finally {deleting=false;}
  }
  Future<void> detail(Map<String,String> p) async {
    final modify=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
      backgroundColor:Colors.white,surfaceTintColor:Colors.transparent,
      title:const Text('자재 상세정보',style:TextStyle(fontSize:16,fontWeight:FontWeight.w600)),
      content:SizedBox(width:640,child:SingleChildScrollView(child:LayoutBuilder(builder:(context,constraints){
        final preview=ClipRRect(borderRadius:BorderRadius.circular(6),child:MaterialSamplePreview(product:p,height:220));
        final info=Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
        Text(p['품목']??'',style:const TextStyle(fontSize:18,fontWeight:FontWeight.w600)),
        const Divider(),
        for(final f in ['category','제조사','제품명 / 모델번호','규격','비고']) Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:100,child:Text(f=='category'?'카테고리':f=='제품명 / 모델번호'?'모델번호':f)),Expanded(child:Text((p[f]??'').isEmpty?'-':p[f]!))])),
        Text(p['id']==null?'테스트 제품':p['active']=='false'?'사용 중지':'사용 중'),
      ]);
      return constraints.maxWidth<500?Column(children:[preview,const SizedBox(height:16),info]):Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:220,child:preview),const SizedBox(width:20),Expanded(child:info)]);
      }))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기')),if(canAdd&&p['id']==null)FilledButton(onPressed:()=>Navigator.pop(ctx,'edit'),child:const Text('수정')),if(canAdd&&p['id']!=null)...[TextButton(onPressed:()=>Navigator.pop(ctx,'delete'),child:const Text('삭제',style:TextStyle(color:Colors.red))),TextButton(onPressed:()=>Navigator.pop(ctx,'active'),child:Text(p['active']=='false'?'재활성화':'사용 중지')),FilledButton(onPressed:()=>Navigator.pop(ctx,'edit'),child:const Text('수정'))]]));
    if(!mounted||modify==null)return;
    if(modify=='edit'){await edit(p);return;}
    if(deleting)return;
    deleting=true;
    try{
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(modify=='delete'?'제품 삭제':'사용 상태 변경'),content:Text(modify=='delete'?'목록에서 삭제합니다. 기존 자료는 보존됩니다.':'제품의 사용 상태를 변경하시겠습니까?'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('취소')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('확인'))]));
      if(!mounted||ok!=true)return;
      final repo=MaterialRepository();
      if(modify=='delete'){await repo.deleteProduct(p['id']!);}else{await repo.setActive(p['id']!,p['active']=='false');}
      if(mounted)await reload();
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('처리 실패: $e')));}
    finally{deleting=false;}
  }
  Future<void> addCategory() async {
    String name='',error='';
    bool busy=false;
    final result=await showDialog<bool>(context:context,barrierDismissible:false,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>PopScope(canPop:!busy,child:AlertDialog(
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),
      title:const Text('카테고리 추가',style:TextStyle(fontSize:16)),
      content:SizedBox(width:300,child:TextField(autofocus:true,enabled:!busy,maxLength:40,onChanged:(v)=>name=v.trim(),decoration:InputDecoration(labelText:'카테고리명',errorText:error.isEmpty?null:error,border:const OutlineInputBorder()))),
      actions:[TextButton(onPressed:busy?null:()=>Navigator.pop(ctx),child:const Text('취소')),FilledButton(onPressed:busy?null:()async{
        if(name.isEmpty||categories.any((c)=>c.toLowerCase()==name.toLowerCase())){refresh(()=>error='이름을 입력하거나 중복을 확인하세요.');return;}
        refresh(()=>busy=true);
        try{await MaterialRepository().addCategory(name);if(ctx.mounted){refresh(()=>busy=false);Navigator.pop(ctx,true);}}
        catch(e){if(ctx.mounted)refresh((){busy=false;error='저장 실패: 중복 또는 권한을 확인하세요.';});}
      },child:const Text('추가'))],
    ))));
    if(mounted&&result==true){await reload();if(mounted&&categories.contains(name))setState(()=>category=name);}
  }
  bool matchesCategory(String? value) => category=='전체' || value==category || (category=='욕실' && (value=='거실 욕실'||value=='안방 욕실'));
  String query = '';
  bool showInactive=false;
  List<Map<String,String>> saved = [];
  String loadError = '';
  int pageIndex=0, request=0;
  bool more=false, loading=false;
  Timer? debounce;
  List<String> brands=[];
  int brandRequest=0;
  Future<void> refreshBrands() async {
    final token=++brandRequest;
    try{
      final result=await MaterialRepository().manufacturers(category:category,includeInactive:showInactive);
      if(mounted&&token==brandRequest)setState(()=>brands=result);
    }catch(e){if(mounted&&token==brandRequest)setState(()=>loadError='제조사 조회 실패: $e');}
  }
  @override void dispose(){debounce?.cancel();super.dispose();}
  void filter(){debounce?.cancel();pageIndex=0;fetchPage();}
  Future<void> fetchPage() async {
    final token=++request;
    setState(()=>loading=true);
    try{final data=await MaterialRepository().page(category:category,manufacturer:manufacturer,search:query,sort:sort,includeInactive:showInactive,offset:pageIndex*48,size:49);
    if(mounted&&token==request)setState((){saved=data.take(48).toList();more=data.length>48;loading=false;loadError='';});}
    catch(e){if(mounted&&token==request)setState((){loading=false;loadError='조회 실패: $e';});}
  }
  @override
  void initState(){super.initState();reload();}
  Future<void> reload() async {
    try{final repo=MaterialRepository();final names=await repo.categories();final allowed=await repo.canAddCategory();if(mounted)setState((){canAdd=allowed;categories..clear()..addAll(protectedCategories.where((n)=>n!='거실 욕실'&&n!='안방 욕실'))..addAll(names.where((n)=>!protectedCategories.contains(n)));if(!categories.contains(category))category='전체';loadError='';});if(mounted){await fetchPage();await refreshBrands();}}
    catch(e){if(mounted)setState(()=>loadError='조회 실패: $e');}
  }
  Future<void> edit([Map<String,String>? old]) async {
    final ok=await editMaterial(context,category=='전체'?'도배지':category,old,categories.where((c)=>c!='전체').toList());
    if(mounted&&ok==true)await reload();
  }
  @override
  Widget build(BuildContext context) {
    final toolbarOutline=OutlinedButton.styleFrom(
      foregroundColor:const Color(0xff285B51),backgroundColor:Colors.white,
      side:const BorderSide(color:Color(0xff829994)),
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(5)),
      padding:const EdgeInsets.symmetric(horizontal:12),
      minimumSize:const Size(0,36),visualDensity:VisualDensity.standard,
      tapTargetSize:MaterialTapTargetSize.shrinkWrap,
      textStyle:const TextStyle(fontSize:13,fontWeight:FontWeight.w500),
    );
    final toolbarFilled=FilledButton.styleFrom(
      backgroundColor:const Color(0xff285B51),foregroundColor:Colors.white,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(5)),
      padding:const EdgeInsets.symmetric(horizontal:12),
      minimumSize:const Size(0,36),visualDensity:VisualDensity.standard,
      tapTargetSize:MaterialTapTargetSize.shrinkWrap,
      textStyle:const TextStyle(fontSize:13,fontWeight:FontWeight.w500),
    );
    final rows=saved;
    final visibleBrands={...brands,...rows.map((p)=>p['제조사']!).where((v)=>v!='전체'&&v.isNotEmpty),if(manufacturer!='전체')manufacturer}.toList()..sort();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('자재관리',style:TextStyle(fontSize:20,fontWeight:FontWeight.w600)),
        const SizedBox(height:8),
        const Text('등록 제품',style:TextStyle(fontSize:13)),
        if(loadError.isNotEmpty) Text(loadError,style:const TextStyle(color:Colors.red)),
        Row(children:[Checkbox(value:showInactive,onChanged:(v){setState((){showInactive=v??false;manufacturer='전체';brands=[];});filter();refreshBrands();}),const Text('사용 중지 포함')]),
        const SizedBox(height:12),
        Row(children:[
          DropdownButton<String>(value:manufacturer,items:[
            for(final c in ['전체',...visibleBrands]) DropdownMenuItem(value:c,child:Text(c=='전체'?'전체 제조사':c)),
          ],onChanged:(v){if(v!=null && v!=manufacturer){setState(()=>manufacturer=v);filter();}}),
          const SizedBox(width:12),
          DropdownButton<String>(value:sort,items:[for(final c in ['제조사순','제품명순']) DropdownMenuItem(value:c,child:Text(c))],onChanged:(v){if(v!=null&&v!=sort){setState(()=>sort=v);filter();}}),
          const SizedBox(width:12),
          Text('${pageIndex+1} 페이지'),
          const Spacer(),
          Flexible(child:SizedBox(height:36,child:TextField(onChanged:(v){query=v.trim();debounce?.cancel();request++;debounce=Timer(const Duration(milliseconds:350),filter);},
            textAlignVertical:TextAlignVertical.center,
            style:const TextStyle(fontSize:13),
            decoration:const InputDecoration(prefixIcon:Icon(Icons.search,size:18),prefixIconConstraints:BoxConstraints(minWidth:36,minHeight:36),hintText:'제품명 / 제조사 검색',isDense:true,contentPadding:EdgeInsets.symmetric(horizontal:12,vertical:0),border:OutlineInputBorder(borderRadius:BorderRadius.all(Radius.circular(5)),borderSide:BorderSide(color:Color(0xffDDE5E3))),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.all(Radius.circular(5)),borderSide:BorderSide(color:Color(0xffDDE5E3))))))),
          const SizedBox(width:8),
          if(canAdd) ...[
            SizedBox(height:36,child:OutlinedButton.icon(style:toolbarOutline,onPressed:()=>downloadMaterialTemplate(context),icon:const Icon(Icons.download,size:16),label:const Text('양식 다운로드'))),
            const SizedBox(width:8),
            SizedBox(height:36,child:OutlinedButton.icon(style:toolbarOutline,onPressed:()async{await importMaterials(context);if(mounted)await reload();},icon:const Icon(Icons.upload_file,size:16),label:const Text('엑셀 등록'))),
            const SizedBox(width:8),
          ],
          SizedBox(height:36,child:FilledButton.icon(style:toolbarFilled,onPressed:canAdd?()=>edit():null,icon:const Icon(Icons.add,size:16),label:const Text('자재 등록'))),
        ]),
        const SizedBox(height:12),
        Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          SizedBox(width:144,child:ListView(children:[
            for(final c in categories) Padding(padding:const EdgeInsets.only(bottom:2),child:ListTile(dense:true,visualDensity:VisualDensity.compact,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6)),selected:c==category,selectedTileColor:const Color(0xffEAF0EE),title:Text(c,style:const TextStyle(fontSize:14)),trailing:canAdd&&!protectedCategories.contains(c)?IconButton(tooltip:'카테고리 삭제',icon:const Icon(Icons.close,size:16),onPressed:()=>deleteCategory(c)):null,onTap:(){if(c!=category){setState((){category=c;manufacturer='전체';brands=[];});filter();refreshBrands();}})),
            if(canAdd) TextButton.icon(onPressed:addCategory,icon:const Icon(Icons.add,size:16),label:const Text('카테고리 추가',style:TextStyle(fontSize:13))),
          ])),
          const VerticalDivider(width:20,color:Color(0xffDDE5E3)),
          Expanded(child:loading?const Center(child:CircularProgressIndicator()):rows.isEmpty?const Center(child:Text('검색 결과가 없습니다.')):GridView.builder(
          gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:240,mainAxisExtent:190,crossAxisSpacing:10,mainAxisSpacing:10),
          itemCount:rows.length,itemBuilder:(context,i){
            final p=rows[i];
            return Card(elevation:0,margin:EdgeInsets.zero,clipBehavior:Clip.antiAlias,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6),side:const BorderSide(color:Color(0xffDDE5E3))),
              child:InkWell(onTap:()=>detail(p),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                RepaintBoundary(child:MaterialSamplePreview(product:p)),
                Padding(padding:const EdgeInsets.all(8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text('${p['category']} · ${p['제조사']}',style:const TextStyle(fontSize:12)),
                  Text(p['active']=='false'?'[사용 중지] ${p['품목']}':p['품목']!,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w600)),
                  Text(p['제품명 / 모델번호']!,style:const TextStyle(fontSize:12)),
                ])),
              ])));
          })),
        ])),
        Row(mainAxisAlignment:MainAxisAlignment.end,children:[IconButton(onPressed:loading||pageIndex==0?null:(){pageIndex--;fetchPage();},icon:const Icon(Icons.chevron_left)),Text('${pageIndex+1}'),IconButton(onPressed:loading||!more?null:(){pageIndex++;fetchPage();},icon:const Icon(Icons.chevron_right))]),
      ]),
    );
  }
}
