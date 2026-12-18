import 'package:flutter/material.dart';
import 'image_preview_dialog.dart';

class ConsultationInputCard extends StatelessWidget {
  final TextEditingController contentController;
  final String type;
  final DateTime selectedDate;
  final String mainManagerName;
  final String? attachedImageUrl;
  final VoidCallback onPickDate;
  final ValueChanged<String?> onTypeChanged;
  final VoidCallback onPickImage;
  final VoidCallback onCancelImage;
  final VoidCallback onSubmitRecord;
  final VoidCallback onSubmitUnresolved;

  const ConsultationInputCard({
    super.key,
    required this.contentController,
    required this.type,
    required this.selectedDate,
    required this.mainManagerName,
    required this.attachedImageUrl,
    required this.onPickDate,
    required this.onTypeChanged,
    required this.onPickImage,
    required this.onCancelImage,
    required this.onSubmitRecord,
    required this.onSubmitUnresolved,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffdceeff)),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('통화·상담 기록 남기기', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
              Text('💡 요약·정리는 AI 요약 기능을 활용하세요', style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: contentController,
            maxLines: 4,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: '통화·문자 내용을 입력하거나 붙여넣고 [등록] 또는 [정해야 할 것]을 누르세요...',
              hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF2563EB))),
            ),
          ),
          if (attachedImageUrl != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                InkWell(
                  onTap: () => ImagePreviewDialog.show(context, attachedImageUrl!),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(attachedImageUrl!, width: 60, height: 60, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onCancelImage,
                  child: const Text('사진 취소', style: TextStyle(color: Colors.red, fontSize: 12)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  InkWell(
                    onTap: onPickDate,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(6),
                        color: Colors.grey[50],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('날짜 ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text('${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 6),
                          const Icon(Icons.calendar_today, size: 14, color: Color(0xFF2563EB)),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(6),
                      color: Colors.grey[50],
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: type,
                        isDense: true,
                        items: const [
                          DropdownMenuItem(value: '통화', child: Text('통화', style: TextStyle(fontSize: 12))),
                          DropdownMenuItem(value: '문자', child: Text('문자', style: TextStyle(fontSize: 12))),
                          DropdownMenuItem(value: '미팅', child: Text('미팅', style: TextStyle(fontSize: 12))),
                          DropdownMenuItem(value: '기타', child: Text('기타', style: TextStyle(fontSize: 12))),
                        ],
                        onChanged: onTypeChanged,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(6),
                      color: Colors.grey[50],
                    ),
                    child: Text(mainManagerName, style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w600)),
                  ),
                  OutlinedButton.icon(
                    onPressed: onPickImage,
                    icon: const Icon(Icons.image_outlined, size: 14),
                    label: const Text('사진 업로드', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black87,
                      side: BorderSide(color: Colors.grey[300]!),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF2563EB),
                      side: const BorderSide(color: Color(0xFF2563EB)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: onSubmitUnresolved,
                    child: const Text('정해야 할 것', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: onSubmitRecord,
                    child: const Text('등록', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
