part of '../home_screen_web.dart';

extension _ProjectMenu on _HomeScreenWebState {
  Widget _projectMenu() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ListTile(
        dense: true, leading: const Icon(Icons.folder_open_outlined, size: 18),
        title: const Text('프로젝트', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        trailing: Icon(_isProjectFolderExpanded ? Icons.expand_less : Icons.expand_more, size: 16),
        onTap: () => _updateView(() => _isProjectFolderExpanded = !_isProjectFolderExpanded),
      ),
      if (_isProjectFolderExpanded)
        for (final item in const {'list':'프로젝트 목록','overview':'프로젝트 현황','payments':'입금 관리','expenses':'결제내역'}.entries)
          if (item.key != 'expenses' || _isAdmin)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 2),
              child: ListTile(
                dense: true, visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                selected: _selectedIndex == 3 && (_projectSubScreen == item.key ||
                    item.key == 'list' && ['detail','edit'].contains(_projectSubScreen)),
                selectedTileColor: const Color(0xFFEAF0EE),
                title: Text(item.value, style: const TextStyle(fontSize: 13)),
                onTap: () => _selectMenu(() => _leaveEstimate(() async {
                  if (!await _confirmReceptionExit() || !mounted) return;
                  _updateView(() {
                    _selectedIndex = 3;
                    _popupIndex = null;
                    _isCustomerDashboard = false;
                    _projectSubScreen = item.key;
                    _selectedProjectId = null;
                    _selectedProjectData = null;
                  });
                })),
              ),
            ),
    ],
  );
}
