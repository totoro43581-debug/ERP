part of '../../schedule_screen_web.dart';

// ===================================================================
// ✅ 수정10차: A안(Navigator.push)용 로더
// - ReceptionDetailScreenWeb가 (data, onBack) 필수인 구조라서
//   여기서 receptions 문서 1건을 로드한 후 상세 위젯에 전달한다.
// ===================================================================
class _ReceptionDetailLoaderWeb extends StatelessWidget {
  final String receptionId;
  const _ReceptionDetailLoaderWeb({required this.receptionId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: ErpStore.instance.collection('receptions').doc(receptionId).get(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            body: Center(child: Text('오류 발생: ${snap.error}')),
          );
        }
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final doc = snap.data!;
        if (!doc.exists) {
          return Scaffold(
            body: Center(child: Text('문서를 찾을 수 없습니다. id=$receptionId')),
          );
        }

        final data = (doc.data() as Map<String, dynamic>);
        data['id'] = receptionId;

        return Scaffold(
          backgroundColor: const Color(0xFFFFFFFF),
          body: SafeArea(
            child: ReceptionDetailScreenWeb(
              data: data,
              onBack: () => Navigator.of(context).pop(),
              onEdit: (_) {},
              onTimeline: (_) {},
            ),
          ),
        );
      },
    );
  }
}
