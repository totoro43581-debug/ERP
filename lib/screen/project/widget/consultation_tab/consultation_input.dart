part of '../project_consultation_tab.dart';

extension _ConsultationInput on _ProjectConsultationTabContentState {
  List<Widget> _consultationInput(BuildContext context) => [
        // Top Input Card: 통화·상담 기록 남기기
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFDDE5E3)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF285B51).withValues(alpha: 0.04),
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
                controller: _contentController,
                readOnly: _saving,
                maxLines: 4,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: '통화·문자 내용을 입력하거나 붙여넣고 [등록] 또는 [정해야 할 것]을 누르세요...',
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400]),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey[300]!)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFF285B51))),
                ),
              ),
              if (_attachedImageUrl != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    InkWell(
                      onTap: () => _showLargeImageView(_attachedImageUrl!),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.network(_attachedImageUrl!, width: 60, height: 60, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _saving ? null : () => _updateView(() => _attachedImageUrl = null),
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
                        onTap: _pickDate,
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
                              Text('${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              const SizedBox(width: 6),
                              const Icon(Icons.calendar_today, size: 14, color: Color(0xFF285B51)),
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
                            value: _type,
                            isDense: true,
                            items: const [
                              DropdownMenuItem(value: '통화', child: Text('통화', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: '문자', child: Text('문자', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: '미팅', child: Text('미팅', style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(value: '기타', child: Text('기타', style: TextStyle(fontSize: 12))),
                            ],
                            onChanged: (v) {
                              if (v != null) _updateView(() => _type = v);
                            },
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
                        child: Text(widget.projectData['siteMainName'] ?? '담당자 지정', style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w600)),
                      ),
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _pickAndUploadImage,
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
                          foregroundColor: const Color(0xFF285B51),
                          side: const BorderSide(color: Color(0xFF285B51)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: _saving ? null : () => _addRecord(isUnresolved: true),
                        child: const Text('협의사항', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF285B51),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: () => _addRecord(isUnresolved: false),
                        child: const Text('상담등록', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ];
}
