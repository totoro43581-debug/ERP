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
            final latest = (await ErpStore.instance.collection('estimates').doc(estimateId).get()).data();
            if (!mounted) return;
            if (latest == null || latest['isDeleted'] == true) return;
            final total = latest['estimateTotal'] as num? ?? 0;
            if (total <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('계약금액을 확인해 주세요.')));
              return;
            }
            final existing = await Supabase.instance.client.from('receptions').select('id').eq('contractEstimate', estimateId).limit(1);
            if (!mounted) return;
            if (existing.isNotEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('이미 계약 전환된 견적입니다.')));
              return;
            }
            estimateData = latest;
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
              'payTotalSupply': total - (total / 11).round(),
              'payTotalVat': (total / 11).round(),
              'payTotalSum': total,
              'payDepositSupply': deposit - (deposit / 11).round(),
              'payDepositVat': (deposit / 11).round(),
              'payDepositSum': deposit,
              'payStartSupply': start - (start / 11).round(),
              'payStartVat': (start / 11).round(),
              'payStartSum': start,
              'payMid1Supply': mid1 - (mid1 / 11).round(),
              'payMid1Vat': (mid1 / 11).round(),
              'payMid1Sum': mid1,
              'payMid2Supply': mid2 - (mid2 / 11).round(),
              'payMid2Vat': 0,
              'payMid2Sum': 0,
              'payFinalSupply': finalPay - (finalPay / 11).round(),
              'payFinalVat': (finalPay / 11).round(),
              'payFinalSum': finalPay,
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
