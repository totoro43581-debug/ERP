part of '../home_screen_web.dart';

extension _Sidebar on _HomeScreenWebState {
  Widget _buildTopBar() {
    return _WebTopBar(
      title: '호호 ERP',
      userName: _displayUserName(_userName),
      isAdmin: _isAdmin,
      onHolidaySync: _runHolidaySync,
      onOpenUsers: () => _leaveEstimate(() => _onPopupTap(98)),
      onOpenRecycleBin: () => _leaveEstimate(() => _onPopupTap(97)),
      onLogout: _logout,
    );
  }

  void _selectMenu(VoidCallback action){
    _shellKey.currentState?.closeDrawer();
    action();
  }

  Widget _buildSidebar() {
    const icons = [
      Icons.inbox_outlined,
      Icons.chat_bubble_outline,
      Icons.request_quote_outlined,
      Icons.folder_open_outlined,
      Icons.calendar_month_outlined,
      Icons.edit_note_outlined,
      Icons.bar_chart_outlined,
      Icons.admin_panel_settings_outlined,
    ];

    final isCustomerActive = _selectedIndex >= 0 && _selectedIndex <= 2;

    return Container(
      width: 184,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFDDE5E3))),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        children: [
          // 📁 고객 관리 폴더 (접수 + 상담 + 견적)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _isCustomerDashboard && isCustomerActive
                        ? UiTokens.selected
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.folder_shared_outlined, size: 18, color: UiTokens.subText),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectMenu(() => _leaveEstimate(() => _updateView(() {
                            _isCustomerDashboard = true;
                            _selectedIndex = 0;
                          }))),
                          child: const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '고객 관리',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: UiTokens.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          _isCustomerFolderExpanded ? Icons.expand_less : Icons.expand_more,
                          size: 16,
                          color: UiTokens.subText,
                        ),
                        onPressed: () => _updateView(() => _isCustomerFolderExpanded = !_isCustomerFolderExpanded),
                      ),
                    ],
                  ),
                ),
                if (_isCustomerFolderExpanded) ...[
                  for (int i = 0; i <= 2; i++) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                      child: InkWell(
                        onTap: () => _selectMenu(() => _leaveEstimate(() {
                          _updateView(() => _isCustomerDashboard = false);
                          _onMenuTap(i);
                        })),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: !_isCustomerDashboard && (_popupIndex == null) && _selectedIndex == i
                                ? UiTokens.selected
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                icons[i],
                                size: 16,
                                color: !_isCustomerDashboard && (_popupIndex == null) && _selectedIndex == i
                                    ? UiTokens.deep
                                    : UiTokens.subText,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _HomeScreenWebState._menuItems[i],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: !_isCustomerDashboard && (_popupIndex == null) && _selectedIndex == i
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: !_isCustomerDashboard && (_popupIndex == null) && _selectedIndex == i
                                      ? UiTokens.deep
                                      : UiTokens.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),

          // 나머지 상위 메뉴들 (3 ~ 6)
          _projectMenu(),
          for (int i = 4; i <= 6; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: InkWell(
                onTap: () => _selectMenu(() => _leaveEstimate(() => _onMenuTap(i))),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: (_popupIndex == null) && _selectedIndex == i
                        ? UiTokens.selected
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        icons[i],
                        size: 18,
                        color: (_popupIndex == null) && _selectedIndex == i
                            ? UiTokens.deep
                            : UiTokens.subText,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _HomeScreenWebState._menuItems[i],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: (_popupIndex == null) && _selectedIndex == i
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: (_popupIndex == null) && _selectedIndex == i
                              ? UiTokens.deep
                              : UiTokens.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          // 📁 관리 폴더 (업체 + 이용자 + 공휴일 + 휴지통)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _selectedIndex == 7 && _managementSubScreen == 'dashboard'
                        ? UiTokens.selected
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.admin_panel_settings_outlined, size: 18, color: UiTokens.subText),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectMenu(() => _updateView(() {
                            _selectedIndex = 7;
                            _managementSubScreen = 'dashboard';
                          })),
                          child: const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '관리',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: UiTokens.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          _isManagementFolderExpanded ? Icons.expand_less : Icons.expand_more,
                          size: 16,
                          color: UiTokens.subText,
                        ),
                        onPressed: () => _updateView(() => _isManagementFolderExpanded = !_isManagementFolderExpanded),
                      ),
                    ],
                  ),
                ),
                if (_isManagementFolderExpanded) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: HomeItemManagementMenu(
                      isAdmin: _isAdmin,
                      expanded: _isItemFolderExpanded,
                      selectedRoute: _selectedIndex == 7 ? _managementSubScreen : '',
                      onToggle: () => _updateView(() => _isItemFolderExpanded = !_isItemFolderExpanded),
                      onOpen: (route) => _selectMenu(() => _leaveEstimate(() => _updateView(() {
                        _popupIndex = null;
                        _selectedIndex = 7;
                        _managementSubScreen = route;
                        _isItemFolderExpanded = true;
                      }))),
                    ),
                  ),
                  // 이용자 관리
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: InkWell(
                      onTap: () => _selectMenu(() => _updateView(() {
                        _selectedIndex = 7;
                        _managementSubScreen = 'users';
                      })),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: _selectedIndex == 7 && _managementSubScreen == 'users'
                              ? UiTokens.selected
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.people_outline, size: 16, color: UiTokens.subText),
                            SizedBox(width: 10),
                            Text('이용자 관리', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // 공휴일 동기화
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: InkWell(
                      onTap: () => _selectMenu(() => _runHolidaySync()),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.event_available_outlined, size: 16, color: UiTokens.subText),
                            SizedBox(width: 10),
                            Text('공휴일 동기화', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // 휴지통 관리
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
                    child: InkWell(
                      onTap: () => _selectMenu(() => _updateView(() {
                        _selectedIndex = 7;
                        _managementSubScreen = 'recycleBin';
                      })),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: _selectedIndex == 7 && _managementSubScreen == 'recycleBin'
                              ? UiTokens.selected
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.delete_outline, size: 16, color: UiTokens.subText),
                            SizedBox(width: 10),
                            Text('휴지통 관리', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Keep ListTile's ink and selection painting above the sidebar's decorated
/// background. Shared by both admin-only entries; no navigation changes.
class HomeAdminMenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const HomeAdminMenuTile({super.key,required this.icon,required this.label,
    required this.selected,required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    type:MaterialType.transparency,
    child:ListTile(
      dense:true,
      visualDensity:VisualDensity.compact,
      minTileHeight:36,
      contentPadding:const EdgeInsets.symmetric(horizontal:12),
      minLeadingWidth:16,
      horizontalTitleGap:10,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8)),
      leading:Icon(icon,size:16,color:selected?UiTokens.deep:UiTokens.subText),
      title:Text(label,style:TextStyle(fontSize:13,fontWeight:selected?FontWeight.w600:FontWeight.w500,
        color:selected?UiTokens.deep:UiTokens.text)),
      selected:selected,selectedTileColor:UiTokens.selected,
      onTap:onTap,
    ),
  );
}

/// Groups master-data screens without changing their routes or permissions.
/// Non-admin users keep their existing vendor access.
class HomeItemManagementMenu extends StatelessWidget {
  final bool isAdmin, expanded;
  final String selectedRoute;
  final VoidCallback onToggle;
  final ValueChanged<String> onOpen;
  const HomeItemManagementMenu({super.key,required this.isAdmin,required this.expanded,
    required this.selectedRoute,required this.onToggle,required this.onOpen});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,
    children:[
      Material(
        color:selectedRoute=='trades'?UiTokens.selected:Colors.transparent,
        borderRadius:BorderRadius.circular(8),
        child:Row(children:[
          Expanded(child:InkWell(
            key:const ValueKey('item-management-parent'),
            borderRadius:BorderRadius.circular(8),
            onTap:isAdmin?()=>onOpen('trades'):onToggle,
            child:const SizedBox(height:36,child:Padding(
              padding:EdgeInsets.only(left:12),
              child:Row(children:[
                Icon(Icons.category_outlined,size:16,color:UiTokens.subText),
                SizedBox(width:10),
                Expanded(child:Text('항목관리',style:TextStyle(fontSize:13,fontWeight:FontWeight.w600))),
              ]),
            )),
          )),
          IconButton(
            key:const ValueKey('item-management-toggle'),
            tooltip:expanded?'항목관리 접기':'항목관리 펼치기',
            onPressed:onToggle,padding:EdgeInsets.zero,
            constraints:const BoxConstraints.tightFor(width:28,height:36),
            icon:Icon(expanded?Icons.expand_less:Icons.expand_more,size:16,color:UiTokens.subText),
          ),
        ]),
      ),
      if(expanded) Padding(
        padding:const EdgeInsets.only(left:12),
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          HomeAdminMenuTile(icon:Icons.business_outlined,label:'업체관리',
            selected:selectedRoute=='vendors',onTap:()=>onOpen('vendors')),
          if(isAdmin)HomeAdminMenuTile(icon:Icons.inventory_2_outlined,label:'자재관리',
            selected:selectedRoute=='materials',onTap:()=>onOpen('materials')),
        ]),
      ),
    ],
  );
}
