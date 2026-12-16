import 'package:hoho/widget/list/responsive_grid.dart';
import 'package:hoho/widget/list/web_list_utils.dart';

typedef ReceptionGrid = ResponsiveGrid;
typedef ReceptionEntry = GridEntry;
ReceptionEntry receptionEntry(
    String id, Map<String, dynamic> data, int number) {
  String s(dynamic value) => (value ?? '').toString();
  return (
    id: id,
    data: {...data, 'id': id},
    values: <String, String>{
      '번호': (number).toString(),
      '지점': s(data['branch']),
      '공실여부': s(data['emptyStatus']),
      '상담예약일': WebListUtils.formatTimestamp(
          data['reservationDate'] ?? data['reservationDateTime']),
      '상담방법': s(data['consultMethod']),
      '접수일자': WebListUtils.formatCreatedAt(data),
      '접수유형': s(data['receptionSource'] ?? data['receptionType']),
      '프로젝트명': s(data['project'] ?? data['projectName']),
      '동/호수': s(data['address2'] ?? data['addressDetail']),
      '평수': s(data['area']),
      '고객명': s(data['customerName']),
      '연락처': s(data['phone1']),
      '상담/계약': WebListUtils.assignedText(data),
    }
  );
}
