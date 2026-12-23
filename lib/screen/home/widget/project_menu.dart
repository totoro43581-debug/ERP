part of '../home_screen_web.dart';

extension _ProjectMenu on _HomeScreenWebState {
  void _openProjectMenu(String key) => _selectMenu(() => _leaveEstimate(() async {
    if (!await _confirmReceptionExit() || !mounted) return;
    if (key == 'expenses' && !_isAdmin) return;
    _updateView(() {
      _selectedIndex = 3;
      _popupIndex = null;
      _isCustomerDashboard = false;
      _projectSubScreen = key;
      _selectedProjectId = null;
      _selectedProjectData = null;
    });
  }));

  Widget _projectMenu() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Container(height: 40, padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: _selectedIndex == 3 && _projectSubScreen == 'dashboard' ? const Color(0xFFEAF0EE) : Colors.transparent, borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        const Icon(Icons.folder_open_outlined, size: 18, color: Colors.black54),
        const SizedBox(width: 10),
        Expanded(child: InkWell(onTap: () => _openProjectMenu('dashboard'), child: const Align(alignment: Alignment.centerLeft, child: Text('프로젝트', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))))),
        IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(), icon: Icon(_isProjectFolderExpanded ? Icons.expand_less : Icons.expand_more, size: 16, color: Colors.black45), onPressed: () => _updateView(() => _isProjectFolderExpanded = !_isProjectFolderExpanded)),
      ])),
    if (_isProjectFolderExpanded)
      for (final item in const [('list','프로젝트 목록',Icons.folder_outlined),('overview','프로젝트 현황',Icons.assignment_outlined),('payments','입금 관리',Icons.account_balance_wallet_outlined),('expenses','결제내역',Icons.receipt_long_outlined)])
        if (item.$1 != 'expenses' || _isAdmin)
          Padding(padding: const EdgeInsets.only(left: 16, top: 2, bottom: 2),
            child: InkWell(onTap: () => _openProjectMenu(item.$1), borderRadius: BorderRadius.circular(8),
              child: Container(height: 36, padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: _selectedIndex == 3 && (_projectSubScreen == item.$1 || item.$1 == 'list' && ['detail','edit'].contains(_projectSubScreen)) ? const Color(0xFFEAF0EE) : Colors.transparent),
                child: Row(children: [Icon(item.$3, size: 16, color: Colors.black54), const SizedBox(width: 10), Text(item.$2, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))])))),
  ]);
}
