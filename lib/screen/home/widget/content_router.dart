part of '../home_screen_web.dart';

extension _ContentRouter on _HomeScreenWebState {
  Widget _buildContent() {
    if (_popupIndex == 98) {
      if (_userSubScreen == 'edit' && _selectedUserId != null) {
        return UserEditScreenWeb(
          userId: _selectedUserId!,
          onBack: () {
            _updateView(() {
              _userSubScreen = 'list';
              _selectedUserId = null;
            });
          },
        );
      }
      return UserListScreenWeb(
        onBack: () {
          _updateView(() {
            _popupIndex = null;
            _selectedIndex = 0;
            _receptionSubScreen = 'list';
          });
        },
        onEditTap: (uid) {
          _updateView(() {
            _selectedUserId = uid;
            _userSubScreen = 'edit';
          });
        },
      );
    }

    if (_popupIndex == 97) {
      return RecycleBinScreenWeb(
        onBack: () {
          _updateView(() {
            _popupIndex = null;
            _selectedIndex = 0;
          });
        },
      );
    }

    if (_selectedIndex == 1) {
      return _ForceConsultation(
        mode: _consultationSubScreen,
        onEditTap: (id) {
          _updateView(() {
            _selectedConsultationId = id;
            _consultationSubScreen = 'edit';
          });
        },
        onDetailTap: (rowData) {
          _updateView(() {
            _selectedConsultationData = rowData;
            _selectedConsultationId = rowData['id']?.toString();
            _consultationSubScreen = 'detail';
          });
        },
        editBuilder: () {
          if (_selectedConsultationId == null) {
            _updateView(() => _consultationSubScreen = 'list');
            return const SizedBox.shrink();
          }

          return ReceptionRegisterScreenWeb(
            editingDocId: _selectedConsultationId!,
            onCancel: () {
              _updateView(() {
                _consultationSubScreen = 'list';
                _selectedConsultationId = null;
                _selectedConsultationData = null;
              });
            },
          );
        },
        detailBuilder: () {
          if (_selectedConsultationData == null) {
            _updateView(() => _consultationSubScreen = 'list');
            return const SizedBox.shrink();
          }

          return ReceptionDetailScreenWeb(
            data: _selectedConsultationData!,
            onCreateEstimate: () => _updateView(() {
              _selectedIndex = 2;
              _selectedEstimateId = null;
              _estimateSubScreen = 'fromConsultation';
            }),
            onBack: () {
              _updateView(() {
                _consultationSubScreen = 'list';
                _selectedConsultationId = null;
                _selectedConsultationData = null;
              });
            },
            onEdit: (id) {
              _updateView(() {
                _selectedConsultationId = id;
                _consultationSubScreen = 'edit';
              });
            },
            onTimeline: (_) {},
          );
        },
      );
    }

    if (_isCustomerDashboard && (_selectedIndex == 0 || _selectedIndex == 1)) {
      return CustomerSalesDashboardWeb(
        onOpenEstimate: () => _onMenuTap(2),
        onOpenReception: () => _updateView(() {
          _isCustomerDashboard = false;
          _onMenuTap(0);
        }),
        onOpenConsultation: () => _updateView(() {
          _isCustomerDashboard = false;
          _onMenuTap(1);
        }),
      );
    }

    switch (_selectedIndex) {
      case 0:
        return _buildReceptionContent();

      case 2:
        return _buildEstimateContent();

      case 3:
        if (_projectSubScreen == 'dashboard') return ProjectDashboard(showExpenses: _isAdmin, onOpen: _openProjectMenu);
        if (_projectSubScreen == 'expenses') {
          return _isAdmin ? const ProjectExpenseListScreen() : const Center(child: Text('접근 권한이 없습니다.'));
        }
        if (['overview','payments'].contains(_projectSubScreen)) {
          return ProjectOverviewScreen(
            key: ValueKey(_projectSubScreen), payments: _projectSubScreen == 'payments',
            onOpen: (id, data) => _updateView(() {
              _selectedProjectId = id;
              _selectedProjectData = data;
              _projectSubScreen = 'detail';
            }),
          );
        }
        if (_projectSubScreen == 'edit') {
          final id = _selectedProjectId;
          if (id == null) {
            _updateView(() => _projectSubScreen = 'list');
            return const SizedBox.shrink();
          }
          return ReceptionRegisterScreenWeb(
            editingDocId: id,
            onCancel: () async {
              try {
                final doc = await ErpStore.instance.collection('receptions').doc(id).get();
                if (doc.exists && doc.data() != null) {
                  _updateView(() {
                    _selectedProjectData = doc.data()!;
                    _projectSubScreen = 'detail';
                  });
                } else {
                  _updateView(() => _projectSubScreen = 'detail');
                }
              } catch (_) {
                _updateView(() => _projectSubScreen = 'detail');
              }
              _saveWorkingState();
            },
          );
        }

        if (_projectSubScreen == 'detail') {
          final data = _selectedProjectData;
          if (data == null) {
            _updateView(() => _projectSubScreen = 'list');
            return const SizedBox.shrink();
          }
          return ProjectDetailScreenWeb(
            projectData: data,
            onBack: () {
              _updateView(() {
                _projectSubScreen = 'list';
                _selectedProjectId = null;
                _selectedProjectData = null;
              });
              _saveWorkingState();
            },
            onEdit: () {
              _updateView(() {
                _projectSubScreen = 'edit';
              });
              _saveWorkingState();
            },
            onOpenEstimateEdit: (estimateId) {
              _updateView(() {
                _selectedIndex = 2;
                _estimateSubScreen = 'edit';
                _selectedEstimateId = estimateId;
              });
              _saveWorkingState();
            },
          );
        }
        return ProjectListScreenWeb(
          onProjectTap: (id, rowData) {
            _updateView(() {
              _selectedProjectId = id;
              _selectedProjectData = rowData;
              _projectSubScreen = 'detail';
            });
            _saveWorkingState();
          },
        );
      case 4:
        if (_scheduleSubScreen == 'detail') {
          final data = _selectedScheduleReceptionData;
          if (data == null) {
            _updateView(() => _scheduleSubScreen = 'calendar');
            return const SizedBox.shrink();
          }

          return ReceptionDetailScreenWeb(
            data: data,
            onBack: () {
              _updateView(() {
                _scheduleSubScreen = 'calendar';
                _selectedScheduleReceptionData = null;
              });
            },
            onEdit: (id) {
              _updateView(() {
                _editFromSchedule = true;
                _selectedReceptionId = id;
                _receptionSubScreen = 'edit';
                _selectedIndex = 0;
              });
            },
            onTimeline: (detailData) {
              _updateView(() {
                _editFromSchedule = true;
                _selectedReceptionData = detailData;
                _receptionSubScreen = 'timeline';
                _selectedIndex = 0;
              });
            },
          );
        }

        return ScheduleScreenWeb(
          onOpenDetail: (receptionId) => _openScheduleReceptionDetail(receptionId),
          onOpenEdit: (receptionId) {
            _updateView(() {
              _editFromSchedule = true;
              _selectedIndex = 0;
              _popupIndex = null;
              _selectedReceptionId = receptionId;
              _receptionSubScreen = 'edit';
              _scheduleSubScreen = 'calendar';
              _selectedScheduleReceptionData = null;
            });
          },
        );

      case 7:
        if (_managementSubScreen == 'materials') return _isAdmin ? const MaterialManagementScreen() : const Center(child:Text('접근 권한이 없습니다.'));
        if (_managementSubScreen == 'trades') return _isAdmin ? const TradeManagementScreen() : const Center(child:Text('접근 권한이 없습니다.'));
        if (_managementSubScreen == 'vendors') {
          return VendorListScreenWeb(
            onBack: () => _updateView(() => _managementSubScreen = 'dashboard'),
          );
        } else if (_managementSubScreen == 'users') {
          return UserListScreenWeb(
            onBack: () => _updateView(() => _managementSubScreen = 'dashboard'),
            onEditTap: (userId) {
              _updateView(() {
                _selectedUserId = userId;
                _userSubScreen = 'edit';
                _onPopupTap(98);
              });
            },
          );
        } else if (_managementSubScreen == 'recycleBin') {
          return RecycleBinScreenWeb(
            onBack: () => _updateView(() => _managementSubScreen = 'dashboard'),
          );
        }
        return ManagementScreenWeb(
          key: ValueKey(_managementResetKey),
          onOpenVendors: () => _updateView(() => _managementSubScreen = 'vendors'),
          onOpenUsers: () => _updateView(() => _managementSubScreen = 'users'),
          onOpenRecycleBin: () => _updateView(() => _managementSubScreen = 'recycleBin'),
          onHolidaySync: _runHolidaySync,
        );

      default:
        final safe = (_selectedIndex >= 0 && _selectedIndex < _HomeScreenWebState._menuItems.length) ? _HomeScreenWebState._menuItems[_selectedIndex] : '';
        return Center(child: Text(safe));
    }
  }
}
