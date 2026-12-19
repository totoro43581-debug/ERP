part of '../../vendor_register_screen_web.dart';

extension _VendorFields on _VendorRegisterScreenWebState {
  Widget _sectionRow(String label, Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

}
