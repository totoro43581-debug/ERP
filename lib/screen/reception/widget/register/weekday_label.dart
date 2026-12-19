part of '../../reception_register_screen_web.dart';

// ✅ (기간 팝오버 내부에서만 쓰는 요일 텍스트) — State 밖에 둬야 안전
class _DowText extends StatelessWidget {
  final String text;
  const _DowText(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12, color: Colors.black54),
      ),
    );
  }
}
