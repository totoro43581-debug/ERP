part of '../home_screen_web.dart';

extension _EstimateRoutes on _HomeScreenWebState {
  Widget _buildEstimateContent() {
    switch (_estimateSubScreen) {
      case 'fromConsultation':
      case 'register':
        final fromConsultation = _estimateSubScreen == 'fromConsultation';
        return EstimateRegisterScreenWeb(
          key: ValueKey(_estimateSubScreen),
          source: fromConsultation ? ConsultationEstimate(_selectedConsultationData!) : null,
          onCancel: () {
            _updateView(() {
              if (fromConsultation) _selectedIndex = 1;
              _estimateSubScreen = 'list';
              _selectedEstimateId = null;
            });
          },
          onCreated: (id) => _updateView(() {
            _selectedEstimateId = id;
            _estimateSubScreen = 'edit';
          }),
        );
      case 'edit':
        return EstimateFormScreenWeb(
          key: _estimateKey,
          estimateId: _selectedEstimateId!,
          onRevisionCreated: (id) => _updateView(() {
            _selectedEstimateId = id;
            _estimateSubScreen = 'edit';
          }),
          onBack: () => _updateView(() {
            _estimateSubScreen = 'list';
            _selectedEstimateId = null;
          }),
        );
      case 'list':
      default:
        return EstimateListScreenWeb(
          onRegisterTap: () {
            _updateView(() {
              _estimateSubScreen = 'register';
              _selectedEstimateId = null;
            });
          },
          onEditTap: (estimateId) {
            _updateView(() {
              _selectedEstimateId = estimateId;
              _estimateSubScreen = 'edit';
            });
          },
          onContract: (estimateId, estimateData) async {
            void notice(String message) {
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
            }
            try {
              final latest = (await ErpStore.instance.collection('estimates').doc(estimateId).get()).data();
              if (!mounted) return;
              if (latest == null || latest['isDeleted'] == true) {
                notice('견적을 찾을 수 없습니다.');
                return;
              }
              final receptionId = latest['receptionId']?.toString().trim() ?? '';
              if (receptionId.isEmpty) {
                notice('프로젝트에 연결된 견적만 계약 설정이 가능합니다.');
                return;
              }
              final ref = ErpStore.instance.collection('receptions').doc(receptionId);
              final project = (await ref.get()).data();
              if (!mounted) return;
              if (project == null || project['isDeleted'] == true ||
                  !['contract', 'construct', 'done'].contains(project['status'])) {
                notice('프로젝트에 등록된 현장만 계약 설정이 가능합니다.');
                return;
              }
              final total = latest['estimateTotal'] as num? ?? 0;
              if (total <= 0) {
                notice('계약금액을 확인해 주세요.');
                return;
              }
              if (project['contractEstimate']?.toString() != estimateId) {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('계약 견적서 설정'),
                    content: Text('선택한 ${latest['version'] ?? latest['revision'] ?? 1}차 견적서를 기존 프로젝트의 계약 견적서로 설정하시겠습니까? 기존 결제금액은 유지됩니다.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('설정')),
                    ],
                  ),
                );
                if (!mounted || confirmed != true) return;
                final current = (await ref.get()).data();
                if (!mounted) return;
                if (current == null || current['isDeleted'] == true ||
                    !['contract', 'construct', 'done'].contains(current['status']) ||
                    current['contractEstimate'] != project['contractEstimate']) {
                  notice('프로젝트 정보가 변경되었습니다. 다시 시도해 주세요.');
                  return;
                }
                await ref.update({'contractEstimate': estimateId, 'updatedAt': ErpStore.serverTime});
              }
              final updated = (await ref.get()).data();
              if (!mounted) return;
              _updateView(() {
                _selectedIndex = 3;
                _selectedProjectId = receptionId;
                _selectedProjectData = {...?updated, 'id': receptionId};
                _projectSubScreen = 'edit';
                _isCustomerDashboard = false;
              });
              notice('계약 견적서가 설정되었습니다.');
            } catch (_) {
              notice('계약 견적서 설정에 실패했습니다. 다시 시도해 주세요.');
            }
          },
        );
    }
  }
}
