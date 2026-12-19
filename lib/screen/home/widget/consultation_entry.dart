part of '../home_screen_web.dart';

class _ForceConsultation extends StatelessWidget {
  final String mode;
  final VoidCallback? onRegisterTap;
  final void Function(String id)? onEditTap;
  final void Function(Map<String, dynamic> rowData)? onDetailTap;

  final Widget Function()? detailBuilder;
  final Widget Function()? editBuilder;

  const _ForceConsultation({
    required this.mode,
    this.onRegisterTap,
    this.onEditTap,
    this.onDetailTap,
    this.detailBuilder,
    this.editBuilder,
  });

  @override
  Widget build(BuildContext context) {
    if (mode == 'edit' && editBuilder != null) return editBuilder!.call();
    if (mode == 'detail' && detailBuilder != null) return detailBuilder!.call();

    return ConsultationListScreenWeb(
      onRegisterTap: onRegisterTap,
      onEditTap: onEditTap,
      onDetailTap: onDetailTap,
    );
  }
}
