import 'package:hoho/widget/list/responsive_grid.dart';
import 'package:hoho/widget/list/web_list_utils.dart';

typedef ReceptionGrid = ResponsiveGrid;
typedef ReceptionEntry = GridEntry;
ReceptionEntry receptionEntry(
    String id, Map<String, dynamic> data, int number) {
  String _s(dynamic value) => (value ?? '').toString();
  return (
    id: id,
    data: {...data, 'id': id},
    values: <String, String>{
      '번호': (number).toString(),
      '지점': _s(data['branch']),
      '공실여부': _s(data['emptyStatus']),
      '상담예약일': WebListUtils.formatTimestamp(
          data['reservationDate'] ?? data['reservationDateTime']),
      '상담방법': _s(data['consultMethod']),
      '접수일자': WebListUtils.formatCreatedAt(data),
      '접수유형': _s(data['receptionSource'] ?? data['receptionType']),
      '프로젝트명': _s(data['project'] ?? data['projectName']),
      '동/호수': _s(data['address2'] ?? data['addressDetail']),
      '평수': _s(data['area']),
      '고객명': _s(data['customerName']),
      '연락처': _s(data['phone1']),
      '상담/계약': WebListUtils.assignedText(data),
    }
  );
}
