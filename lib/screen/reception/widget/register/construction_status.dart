part of '../../reception_register_screen_web.dart';

extension _ConstructionStatus on _ReceptionRegisterScreenWebState {
  Widget _constructDetailView(TextStyle labelStyle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('시공 상세', style: labelStyle),
        const SizedBox(height: 12),
        // TODO: 시공 화면 구성 여기서 채우기
      ],
    );
  }

  Widget _doneDetailView(TextStyle labelStyle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('완료 상세', style: labelStyle),
        const SizedBox(height: 12),
        // TODO: 완료 화면 구성 여기서 채우기
      ],
    );
  }
}
