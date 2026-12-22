part of '../../reception_register_screen_web.dart';

extension _FormControls on _ReceptionRegisterScreenWebState {
  // ---------------- 공용 입력/레이블 ----------------
  Widget _row(String label, TextStyle labelStyle, {required Widget child}) {
    return Padding(
      key: ValueKey("reception-field-$label"),
      padding: EdgeInsets.symmetric(vertical: widget.contractOnly ? 6 : 8),
      child: LayoutBuilder(builder: (_, box) {
        if (box.maxWidth < 620)
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [Text(label, style: labelStyle), const SizedBox(height: 6), child]);
        return Row(
          crossAxisAlignment: widget.contractOnly ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: widget.contractOnly ? 180 : 144,
              child: Padding(
                padding: EdgeInsets.only(top: widget.contractOnly ? 0 : 10),
                child: Text(label, style: labelStyle),
              ),
            ),
            Expanded(child: child),
          ],
        );
      }),
    );
  }

  Widget _divider() => Divider(height: widget.contractOnly ? 5 : 10, thickness: 1, color: widget.contractOnly ? const Color(0xFFDDE5E3) : const Color(0xFFDCEEFF));

  Widget _tf(
    TextEditingController c, {
    String? hint,
    TextInputType? inputType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: c,
      keyboardType: inputType,
      inputFormatters: inputFormatters,
      decoration: _decoration(hintText: hint),
      onChanged: (_) => _updateView(() {
        // 사용자가 프로젝트명 직접 수정했는지 체크
        if (c == _projectNameController && !_settingProject) {
          _projectUserEdited = true;
        }
      }),
    );
  }

  InputDecoration _decoration({String? hintText}) {
    if (widget.contractOnly) {
      return InputDecoration(hintText: hintText, isDense: true, constraints: const BoxConstraints(minHeight: 34), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9), enabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(4)), borderSide: BorderSide(color: Color(0xFFDDE5E3))), focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(4)), borderSide: BorderSide(color: Color(0xFF285B51))));
    }
    return const InputDecoration(
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          borderSide: BorderSide(color: Color(0xffcddbe9))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          borderSide: BorderSide(color: Colors.black87, width: 1.4)),
      hintStyle: TextStyle(fontSize: 14, color: Color(0xff66768a)),
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ).copyWith(hintText: hintText);
  }

  Widget _radioChip({
    required String? groupValue,
    required String value,
    required ValueChanged<String?> onChanged,
    required String label,
    Color? selectedColor,
  }) {
    final selected = groupValue == value;
    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 18,
            color: selected ? (selectedColor ?? Colors.black) : Colors.black45,
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  // ✅ 공통 MenuField 래퍼
  Widget _menuField<T>({
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) toText,
    required ValueChanged<T> onSelected,
  }) {
    return MenuField<T>(
      label: label,
      value: value,
      items: items,
      toText: toText,
      onSelected: onSelected,
    );
  }

  // == 담당자 드롭다운 공용 위젯 (value, items 모두 String id)
  Widget _userDropdown({
    required String label,
    required String? valueId,
    required ValueChanged<String?> onChanged,
    bool requiredManager = false,
  }) {
    final selected = _userById.containsKey(valueId) ? valueId : null;
    return DropdownButtonFormField<String>(
      initialValue: selected ?? (requiredManager ? null : ''),
      isExpanded: true,
      decoration: const InputDecoration(
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            borderSide: BorderSide(color: Color(0xffcddbe9))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            borderSide: BorderSide(color: Colors.black87, width: 1.4)),
        hintStyle: TextStyle(fontSize: 14, color: Color(0xff66768a)),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ).copyWith(labelText: label),
      items: [
        if (!requiredManager) const DropdownMenuItem(value: '', child: Text('-')),
        for (final user in _userOptions) DropdownMenuItem(value: user.id, child: Text(user.name)),
      ],
      onChanged: (v) => _updateView(() => onChanged(v == '' ? null : v)),
    );
  }

  // ---------------- 팝오버/캘린더 ----------------
  Widget _dateFieldAnchor({
    required GlobalKey anchorKey,
    required String text,
    required String hint,
    required VoidCallback onTap,
  }) {
    final showPlaceholder = text.isEmpty;
    return InkWell(
      key: anchorKey,
      onTap: onTap,
      child: InputDecorator(
        decoration: _decoration().copyWith(hintText: null),
        isEmpty: showPlaceholder,
        child: Row(
          children: [
            Expanded(
              child: Text(
                showPlaceholder ? hint : text,
                style: TextStyle(
                  color: showPlaceholder ? Colors.black45 : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.calendar_today, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _resetButton({required VoidCallback onPressed}) {
    return SizedBox(
      height: 40,
      child: OutlinedButton(onPressed: onPressed, child: const Text('초기화')),
    );
  }
}
