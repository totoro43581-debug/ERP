part of '../project_schedule_tab.dart';

/// Even a single eligible vendor must be explicitly chosen. Cancel returns
/// null; the empty map means the user deliberately registers without a vendor.
Future<Map<String,dynamic>?> showScheduleVendorChoice(
  BuildContext context,String category,String vendorCategory,List<Map<String,dynamic>> choices,
) => showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>AlertDialog(
  title:Text('$category · 업체 선택',style:const TextStyle(fontSize:16)),
  content:SizedBox(width:400,child:SingleChildScrollView(child:Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
      Text(choices.isEmpty?'선택 가능한 협력업체가 없습니다.':'담당 업체를 직접 선택하세요.',style:const TextStyle(fontSize:13)),
      const SizedBox(height:8),
      for(final v in choices)ListTile(
        key:ValueKey('schedule-vendor:${v['id']}'),dense:true,
        title:Text(v['name'].toString()),subtitle:Text((v['category']??vendorCategory).toString()),
        onTap:()=>Navigator.pop(ctx,v),
      ),
    ],
  ))),
  actions:[
    TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('취소')),
    TextButton(onPressed:()=>Navigator.pop(ctx,<String,dynamic>{}),child:const Text('업체 없이 등록')),
  ],
));

extension _AssignmentDialogs on _ProjectScheduleTabContentState {
  Future<void> _showVendorAssignmentDialog(Map<String, dynamic> item, int index) async {
    if (_isEditingSchedule || _scheduleBusy) return;
    final category = (item['category'] ?? '기타').toString();
    final vendorCategory=(item['vendorCategory']??category).toString();
    List<Map<String,dynamic>> matchedVendors;
    try {
      final stored=item['vendorCategories'];
      final categories=stored is List?stored.whereType<String>().toList():[vendorCategory];
      final storedIds=item['linkedVendorIds'];
      final ids=storedIds is List?storedIds.whereType<String>().toList():[if((item['linkedVendorId']??'').toString().isNotEmpty)item['linkedVendorId'].toString()];
      matchedVendors=TradeCatalog.restrictLinkedVendors(TradeCatalog.vendorsForItems(TradeCatalog.vendorsInCategories(await TradeCatalog.approvedVendorChoices(),categories),[(item['estimateItemCode']??'').toString()]),ids);
    } catch (_) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('업체 조회 실패. 다시 시도해 주세요.')));
      return;
    }

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Row(
          children: [
            const Icon(Icons.business, color: Color(0xFF285B51), size: 20),
            const SizedBox(width: 8),
            Text('$category 공정 업체 선택 및 관리', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 440,
          height: (matchedVendors.length * 64.0 + 76).clamp(140.0, 340.0).toDouble(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('현재 지정된 업체: ${item['vendorName'] ?? '(업체 미지정)'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF285B51))),
              const SizedBox(height: 12),
              const Text('해당 공정을 담당할 업체를 선택하세요', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Expanded(
                child: matchedVendors.isEmpty
                    ? const Center(
                        child: Text('등록된 협력 업체가 없습니다.\n[관리 > 업체 관리]에서 업체를 먼저 등록해주세요.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                      )
                    : ListView.builder(
                        itemCount: matchedVendors.length,
                        itemBuilder: (context, vIndex) {
                          final v = matchedVendors[vIndex];
                          final isCurrent = item['vendorId']!=null?v['id']==item['vendorId']:v['name']==item['vendorName'];
                          return ListTile(
                            dense: true,
                            title: Text(v['name'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: isCurrent ? const Color(0xFF285B51) : Colors.black87)),
                            subtitle: Text((v['category']??vendorCategory).toString()),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isCurrent ? const Color(0xFF16A34A) : const Color(0xFF285B51),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(60, 28),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              onPressed: () async {
                                if (_scheduleBusy) return;
                                Navigator.pop(ctx);
                                final selectedCategory=(v['category']??vendorCategory).toString();
                                final details=await _vendorDetails(v,selectedCategory);
                                if(!mounted||_scheduleBusy||details==null||index>=_scheduleList.length||!identical(_scheduleList[index],item))return;
                                _updateView(()=>_scheduleList[index]={...item,...details,'vendorCategory':selectedCategory});
                                if (!await _saveAssignments() || !mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('$category 공정 담당 업체가 [${v['name']}]로 변경되었습니다.')),
                                );
                              },
                              child: Text(isCurrent ? '선택됨' : '선택', style: const TextStyle(fontSize: 12)),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('닫기', style: TextStyle(color: Colors.grey))),
        ],
      ),
    );
  }

  Future<Map<String,dynamic>?> _vendorDetails(Map<String,dynamic> vendor,String category) async{
    try{
      final id=vendor['id'].toString();
      final data=(await ErpStore.instance.collection('receptions').doc(id).get()).data();
      if(data==null||data['isVendor']!=true||data['isDeleted']==true||data['status']!='승인'||!TradeCatalog.registeredVendorCategories(data).contains(category))throw StateError('vendor changed');
      return {'vendorId':id,'vendorName':data['vendorName']??vendor['name'],'name':data['name']??'','phone':data['phone']??''};
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('선택한 업체 정보를 확인할 수 없습니다. 다시 선택해 주세요.')));
      return null;
    }
  }

  Future<void> _addScheduleWithVendor(DateTime day,String category,String vendorCategory,{
    String itemCode='',String itemName='',List<String>? tradeVendorCategories,List<String> linkedVendorIds=const [],
  }) async{
    if(!mounted||_scheduleBusy||_isEditingSchedule)return;
    _updateView(()=>_scheduleBusy=true);
    Map<String,dynamic> selectedVendor={};
    final categories=tradeVendorCategories??[if(vendorCategory.isNotEmpty)vendorCategory];
    var selectedCategory=vendorCategory;
    try{
      final choices=categories.isEmpty?<Map<String,dynamic>>[]:
        TradeCatalog.restrictLinkedVendors(TradeCatalog.vendorsForItems(TradeCatalog.vendorsInCategories(await TradeCatalog.approvedVendorChoices(),categories),[itemCode]),linkedVendorIds);
      if(!mounted)return;
      final selected=await showScheduleVendorChoice(context,category,vendorCategory,choices);
      if(!mounted||selected==null)return;
      if(selected.isNotEmpty){
        selectedCategory=(selected['category']??vendorCategory).toString();
        final details=await _vendorDetails(selected,selectedCategory);
        if(details==null)return;
        selectedVendor=details;
      }
      if(!mounted)return;
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('업체 조회 실패. 공정을 등록하지 않았습니다.')));
      return;
    }finally{
      if(mounted)_updateView(()=>_scheduleBusy=false);
    }
    if(!mounted)return;
    final date='${day.year}-${day.month.toString().padLeft(2,'0')}-${day.day.toString().padLeft(2,'0')}';
    _updateView(()=>_scheduleList.add({
      'category':category,'vendorCategory':selectedCategory,
      if(tradeVendorCategories!=null)'vendorCategories':categories,
      if(linkedVendorIds.isNotEmpty)'linkedVendorIds':linkedVendorIds,
      'vendorName':'','name':'-','phone':'-',...selectedVendor,
      if(itemCode.isNotEmpty)'estimateItemCode':itemCode,
      if(itemName.isNotEmpty)'estimateItemName':itemName,
      'startDate':date,'endDate':date,
    }));
    if(!await _saveAssignments()||!mounted)return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(selectedVendor.isEmpty?'$category 공정 등록 · 업체 미지정':'$category 공정 · ${selectedVendor['vendorName']} 등록')));
  }

  Future<void> _showEstimateItemSelection(DateTime day) async{
    if(!mounted||_scheduleBusy)return;
    _updateView(()=>_scheduleBusy=true);
    List<Map<String,dynamic>> lines=[];
    try{
      final projectId=(widget.projectData['id']??widget.projectData['docId']??widget.projectData['receptionId']??widget.projectData['documentId']??'').toString();
      if(projectId.isEmpty)throw StateError('project missing');
      final project=(await ErpStore.instance.collection('receptions').doc(projectId).get()).data();
      if(project==null||project['isDeleted']==true)throw StateError('project missing');
      final id=(project['contractEstimate']??'').toString();
      if(id.isEmpty)throw StateError('contract missing');
      final snapshot=project['contractEstimateSnapshot'];
      Map? estimate;
      if(snapshot is Map&&snapshot['estimateId']?.toString()==id&&snapshot['estimate'] is Map){
        estimate=snapshot['estimate'] as Map;
      }else{
        final linked=(await ErpStore.instance.collection('estimates').doc(id).get()).data();
        if(linked!=null&&linked['receptionId']?.toString()==projectId&&linked['isDeleted']!=true&&linked['isTestEstimate']!=true)estimate=linked;
      }
      final raw=estimate?['estimateLines'];
      if(raw is! List)throw StateError('estimate missing');
      await TradeCatalog.load();
      lines=raw.whereType<Map>().where((l)=>l['isExcluded']!=true&&l['isExcluded']!='true'&&(num.tryParse('${l['quantity']}')??0)>0)
        .map((l)=>Map<String,dynamic>.from(l)).toList();
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('연결된 계약 견적 또는 항목관리 정보를 확인할 수 없습니다.')));
      return;
    }finally{if(mounted)_updateView(()=>_scheduleBusy=false);}
    if(!mounted)return;
    var search='';
    final selected=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      title:const Text('계약 견적 품목 선택',style:TextStyle(fontSize:16)),
      content:SizedBox(width:460,height:360,child:Column(children:[
        TextField(onChanged:(v)=>refresh(()=>search=v.trim()),decoration:const InputDecoration(hintText:'품목 검색',prefixIcon:Icon(Icons.search),isDense:true)),
        Expanded(child:ListView(children:[
          for(final l in lines)
            if('${l['name']} ${l['group']}'.contains(search))
              ListTile(dense:true,title:Text((l['name']??'').toString()),subtitle:Text(
                TradeCatalog.label(TradeCatalog.estimateCodeFor((l['code']??'').toString(),(l['group']??'').toString())??'미분류')),
                onTap:()=>Navigator.pop(ctx,l)),
        ])),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('닫기'))],
    )));
    if(!mounted||selected==null)return;
    final code=(selected['code']??'').toString();
    final group=(selected['group']??'').toString();
    final trade=TradeCatalog.estimateCodeFor(code,group);
    await _addScheduleWithVendor(day,trade==null?group:TradeCatalog.label(trade),'',
      tradeVendorCategories:TradeCatalog.vendorCategoriesForTrade(trade),
      linkedVendorIds:TradeCatalog.linkedVendorIds(code),
      itemCode:code,itemName:(selected['name']??'').toString());
  }

  Future<void> _showCategorySelectionDialog(DateTime day) async {
    final allCategories = [
      '철거', '바닥철거', '목공', '목자재', '도배', '도배지', '바닥시공', '바닥재', '중문', '문/문틀', '문시공', '가구',
      '타일시공', '타일자재', '도기', '설비', '도장', '필름', '전기', '전기자재', '시스템에어컨', '샷시', '샷시시공',
      '보양', '동의서', '실리콘', '철물', '유리', '잡철', '방통', '가스', '줄눈', '파티션', '전체청소', '경량',
      '돔천정', '보일러', '도어락', '자동문', '관리사무소', '기타', '직원', '큐비클', '누수'
    ];

    final groups = <String, List<String>>{
      '전체': allCategories,
      '기초': ['철거', '바닥철거', '보양', '목공', '방통', '설비', '전기', '경량', '가스', '누수'],
      '마감': ['도배', '바닥시공', '타일시공', '도장', '필름', '줄눈', '실리콘', '전체청소'],
      '자재': ['목자재', '도배지', '바닥재', '타일자재', '전기자재', '도기', '철물', '유리'],
      '설치': ['중문', '문/문틀', '문시공', '가구', '시스템에어컨', '샷시', '샷시시공', '도어락', '자동문', '보일러', '파티션', '돔천정', '큐비클', '잡철'],
    };
    groups['기타'] = allCategories.where((c) => !groups.entries.where((e) => e.key != '전체').any((e) => e.value.contains(c))).toList();
    var selectedGroup = '전체';
    var query = '';
    if (!mounted || _scheduleBusy) return;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (context, refresh) {
        final visible = (query.trim().isEmpty ? groups[selectedGroup]! : allCategories).where((c) => c.toLowerCase().contains(query.trim().toLowerCase())).toList();
        return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Row(
          children: [
            const Icon(Icons.calendar_month, color: Color(0xFF285B51), size: 20),
            const SizedBox(width: 8),
            Text('${day.month}월 ${day.day}일 공정 선택', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SizedBox(
          width: 520,
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                autofocus: true,
                onChanged: (value) => refresh(() => query = value),
                decoration: const InputDecoration(
                  hintText: '공정명 검색',
                  prefixIcon: Icon(Icons.search, size: 18),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: groups.keys.map((group) => TextButton(
                  onPressed: () => refresh(() => selectedGroup = group),
                  style: TextButton.styleFrom(
                    foregroundColor: selectedGroup == group ? const Color(0xFF285B51) : Colors.black54,
                    backgroundColor: selectedGroup == group ? const Color(0xFFEAF0EE) : Colors.transparent,
                  ),
                  child: Text(group),
                )).toList()),
              ),
              const SizedBox(height: 8),
              Text('${visible.length}개 공정', style: const TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 6),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F8F7),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFDDE5E3)),
                  ),
                  child: visible.isEmpty ? const Center(child: Text('검색 결과가 없습니다.')) : Scrollbar(
                    thumbVisibility: false,
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: visible.map((cat) {
                          return InkWell(
                            onTap: () async {
                              if (_scheduleBusy) return;
                              Navigator.pop(ctx);
                              await _addScheduleWithVendor(day,cat,cat);
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFDDE5E3)),
                              ),
                              child: Text(
                                cat,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed:()async{Navigator.pop(ctx);await _showEstimateItemSelection(day);},child:const Text('견적 품목에서 선택')),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('닫기', style: TextStyle(color: Colors.grey)),
          ),
        ],
      );
      }),
    );
  }
}
