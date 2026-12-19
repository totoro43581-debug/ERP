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
            final total = (estimateData['estimateTotal'] as num?)?.toInt() ?? 0;
            final deposit = (total * 0.10).round();
            final start = (total * 0.30).round();
            final mid1 = (total * 0.40).round();
            final mid2 = 0;
            final finalPay = total - (deposit + start + mid1 + mid2);

            final nowIso = DateTime.now().toIso8601String();
            final receptionData = {
              'customerName': estimateData['customerName'] ?? '',
              'phone1': estimateData['phone1'] ?? estimateData['phone'] ?? '',
              'project': estimateData['estimateTitle'] ?? estimateData['estimateName'] ?? '견적 계약',
              'address1': estimateData['address1'] ?? estimateData['address'] ?? '',
              'address2': estimateData['address2'] ?? '',
              'status': 'contract',
              'contractEstimate': estimateId,
              'payTotalSupply': total,
              'payTotalVat': (total * 0.1).round(),
              'payTotalSum': total + (total * 0.1).round(),
              'payDepositSupply': deposit,
              'payDepositVat': (deposit * 0.1).round(),
              'payDepositSum': deposit + (deposit * 0.1).round(),
              'payStartSupply': start,
              'payStartVat': (start * 0.1).round(),
              'payStartSum': start + (start * 0.1).round(),
              'payMid1Supply': mid1,
              'payMid1Vat': (mid1 * 0.1).round(),
              'payMid1Sum': mid1 + (mid1 * 0.1).round(),
              'payMid2Supply': mid2,
              'payMid2Vat': 0,
              'payMid2Sum': 0,
              'payFinalSupply': finalPay,
              'payFinalVat': (finalPay * 0.1).round(),
              'payFinalSum': finalPay + (finalPay * 0.1).round(),
              'isDeleted': false,
              'createdAt': nowIso,
              'createdAtTs': nowIso,
            };

            final record = await Supabase.instance.client
                .from('receptions')
                .insert(receptionData)
                .select()
                .single();
            final newId = record['id']?.toString() ?? '';

            if (!mounted) return;
            _updateView(() {
              _selectedIndex = 0;
              _selectedReceptionId = newId;
              _receptionSubScreen = 'edit';
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('견적을 기반으로 프로젝트 최초 계약서가 생성되었습니다!')),
            );
          },
        );
    }
  }
}
