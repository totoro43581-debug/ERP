import 'package:supabase_flutter/supabase_flutter.dart';
import 'project_settlement.dart';

class ProjectDashboardRepository{
  Future<Map<String,dynamic>> detail(String projectId,String section,int page)async{
    final raw=await Supabase.instance.client.rpc('hoho_project_dashboard_detail',params:{'project_key':projectId,'section_key':section,'page_no':page});
    return Map<String,dynamic>.from(raw as Map);
  }
  Future<ProjectDashboard> load(String projectId)async{
    if(projectId.trim().isEmpty)throw StateError('프로젝트 식별 정보 없음');
    final result=await Supabase.instance.client.rpc('hoho_project_dashboard_read',params:{'project_key':projectId});
    return ProjectDashboard(Map<String,dynamic>.from(result as Map));
  }
}

class ProjectDashboard{
  final Map<String,dynamic> data;
  ProjectDashboard(this.data);
  bool get isTestProject=>data['isTestProject']==true;
  bool get hasOperations=>data['operations'] is Map;
  ProjectSettlement get finance=>ProjectSettlement(Map<String,dynamic>.from(data['finance'] as Map));
  Map<String,dynamic>? section(String key){
    final raw=data['operations'];
    if(raw is! Map||raw[key] is! Map)return null;
    return Map<String,dynamic>.from(raw[key] as Map);
  }
  int? count(String sectionKey,String key)=>ProjectSettlement.money(section(sectionKey)?[key]);
  String get status=>switch(data['status']){'contract'=>'계약','construct'=>'시공중','done'=>'완료',_=>'확인 필요'};
}
