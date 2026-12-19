part of '../../estimate_register_screen_web.dart';

extension _RegistrationFields on _EstimateRegisterScreenWebState {
  Widget _label(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            required ? '*$text' : text,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    String? hint,
    List<TextInputFormatter>? inputFormatters,
    TextInputType? keyboardType,
    bool enabled = true,
  }) {
    return SizedBox(
      height: 38,
      child: TextField(
        onChanged: (_) => _updateView(() {}),
        controller: controller,
        enabled: enabled,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Color(0xFFDCEEFF)),
          ),
        ),
      ),
    );
  }

  Widget _dateField({
    required String label,
    required bool required,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: required),
        SizedBox(
          height: 38,
          child: InkWell(
            onTap: onTap,
            child: InputDecorator(
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFFDCEEFF)),
                ),
              ),
              child: Text(
                _fmtDate(value),
                style: TextStyle(
                  fontSize: 13,
                  color: value == null ? Colors.black38 : Colors.black87,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -----------------------------
  // Build
  // -----------------------------
}

class _FieldPair extends StatelessWidget {
  final List<Widget> children;
  const _FieldPair({required this.children});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, box) {
        if (box.maxWidth >= 480) return Row(children: children);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final widget in children)
            if (widget is Expanded)
              widget.child
            else if (widget is SizedBox && widget.child == null)
              const SizedBox(height: 12)
            else
              widget
        ]);
      });
}
