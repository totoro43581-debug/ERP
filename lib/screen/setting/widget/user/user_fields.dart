part of '../../user_edit_screen_web.dart';

extension _UserFields on _UserEditScreenWebState {
  Widget _radioRow(String title, List<String> items, String value, ValueChanged<String> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            runSpacing: 12,
            children: items.map((it) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Radio<String>(
                    value: it,
                    groupValue: value,
                    onChanged: (v) => onChanged(v ?? it),
                  ),
                  Text(it),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

}
