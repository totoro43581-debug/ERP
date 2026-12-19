part of '../contract_info_dialog.dart';

extension _PaymentRow on _ContractInfoDialogState {
  Widget _buildRow(String label, TextEditingController sCtrl, TextEditingController vCtrl, TextEditingController tCtrl, {TextEditingController? dCtrl, bool? confirmVal, ValueChanged<bool?>? onConfirm, bool readOnly = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 85, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Color(0xFF334155)))),
          const SizedBox(width: 4),
          SizedBox(width: 115, child: TextField(controller: sCtrl, readOnly: readOnly, decoration: InputDecoration(isDense: true, filled: readOnly, fillColor: readOnly ? const Color(0xFFF1F5F9) : Colors.white, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)))),
          const SizedBox(width: 4),
          SizedBox(width: 115, child: TextField(controller: vCtrl, readOnly: readOnly, decoration: InputDecoration(isDense: true, filled: readOnly, fillColor: readOnly ? const Color(0xFFF1F5F9) : Colors.white, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)))),
          const SizedBox(width: 4),
          SizedBox(width: 115, child: TextField(controller: tCtrl, readOnly: readOnly, decoration: InputDecoration(isDense: true, filled: readOnly, fillColor: readOnly ? const Color(0xFFF1F5F9) : Colors.white, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6)))),
          const SizedBox(width: 6),
          if (dCtrl != null) ...[
            SizedBox(
              width: 145,
              child: TextField(
                controller: dCtrl,
                readOnly: true,
                onTap: () => _pickDate(dCtrl),
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  hintText: '날짜선택',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today, size: 11),
                    onPressed: () => _pickDate(dCtrl),
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(width: 149),
          ],
          const SizedBox(width: 6),
          if (confirmVal != null && onConfirm != null) ...[
            SizedBox(
              width: 52,
              child: Center(
                child: Checkbox(value: confirmVal, onChanged: onConfirm, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
              ),
            ),
          ] else ...[
            const SizedBox(width: 52),
          ]
        ],
      ),
    );
  }

}
