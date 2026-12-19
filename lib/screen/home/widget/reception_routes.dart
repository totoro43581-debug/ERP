part of '../home_screen_web.dart';

extension _ReceptionRoutes on _HomeScreenWebState {
  Widget _buildReceptionContent() {
    switch (_receptionSubScreen) {
      case 'register':
        return ReceptionRegisterScreenWeb(
          onCancel: () => _updateView(() => _receptionSubScreen = 'list'),
        );

      case 'edit':
        final id = _selectedReceptionId;
        if (id == null) {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }

        void goBackAfterEdit() {
          if (_editFromSchedule) {
            _updateView(() {
              _editFromSchedule = false;
              _selectedIndex = 4;
              _scheduleSubScreen = 'calendar';
              _selectedReceptionId = null;
              _selectedReceptionData = null;
            });
            return;
          }

          if (_editFromProject) {
            _updateView(() {
              _editFromProject = false;
              _selectedIndex = 3;
              _projectSubScreen = 'detail';
              _selectedReceptionId = null;
              _selectedReceptionData = null;
            });
            return;
          }

          _updateView(() {
            _receptionSubScreen = 'list';
            _selectedReceptionId = null;
            _selectedReceptionData = null;
          });
        }

        return ReceptionRegisterScreenWeb(
          editingDocId: id,
          onCancel: goBackAfterEdit,
        );

      case 'detail':
        final data = _selectedReceptionData;
        if (data == null) {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }
        return ReceptionDetailScreenWeb(
          data: data,
          onBack: () {
            _updateView(() {
              _receptionSubScreen = 'list';
              _selectedReceptionId = null;
              _selectedReceptionData = null;
            });
          },
          onEdit: (id) {
            _updateView(() {
              _selectedReceptionId = id;
              _receptionSubScreen = 'edit';
            });
          },
          onTimeline: (detailData) {
            _updateView(() {
              _selectedReceptionData = detailData;
              _receptionSubScreen = 'timeline';
            });
          },
        );

      case 'timeline':
        final data = _selectedReceptionData;
        if (data == null) {
          _receptionSubScreen = 'list';
          return _buildReceptionContent();
        }
        return ReceptionTimelineScreenWeb(
          data: data,
          onBack: () => _updateView(() => _receptionSubScreen = 'detail'),
          onDetail: () => _updateView(() => _receptionSubScreen = 'detail'),
        );

      case 'list':
      default:
        return ReceptionListScreenWeb(
          onRegisterTap: () => _updateView(() => _receptionSubScreen = 'register'),
          onEditTap: (id) {
            _updateView(() {
              _selectedReceptionId = id;
              _receptionSubScreen = 'edit';
            });
          },
          onDetailTap: (rowData) {
            _updateView(() {
              _selectedReceptionData = rowData;
              _selectedReceptionId = rowData['id']?.toString();
              _receptionSubScreen = 'detail';
            });
          },
        );
    }
  }
}
