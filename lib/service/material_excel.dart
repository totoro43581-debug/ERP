import 'dart:typed_data';
import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

class MaterialExcelRow {
  final int number;
  final Map<String,String> values;
  final Uint8List? image;
  final String? mime;
  MaterialExcelRow(this.number,this.values,this.image,this.mime);
}

class MaterialExcel {
  static const headers=['이미지','카테고리','제조사','제품명','모델번호','규격','비고'];
  static Uint8List template({List<String> headers=MaterialExcel.headers,List<String> categories=const []}){
    final categoryCount=categories.isEmpty?1:categories.length;
    final categoryRows=List.generate(categories.length,(i)=>'<row r="${i+1}"><c r="A${i+1}" t="inlineStr"><is><t>${categories[i].replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')}</t></is></c></row>').join();
    final files=<String,String>{
      '[Content_Types].xml':'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>',
      '_rels/.rels':'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>',
      'xl/workbook.xml':'<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="자재등록" sheetId="1" r:id="rId1"/><sheet name="카테고리목록" sheetId="2" state="hidden" r:id="rId2"/></sheets><definedNames><definedName name="MaterialCategories">카테고리목록!\$A\$1:\$A$categoryCount</definedName></definedNames></workbook>',
      'xl/_rels/workbook.xml.rels':'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/></Relationships>',
      'xl/worksheets/sheet1.xml':'<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><cols><col min="1" max="1" width="20" customWidth="1"/><col min="2" max="7" width="24" customWidth="1"/></cols><sheetData><row r="1" ht="28" customHeight="1">${List.generate(headers.length,(i)=>'<c r="${String.fromCharCode(65+i)}1" t="inlineStr"><is><t>${headers[i]}</t></is></c>').join()}</row></sheetData><autoFilter ref="A1:G501"/><dataValidations count="1"><dataValidation type="list" allowBlank="1" showErrorMessage="1" errorTitle="카테고리 확인" error="목록에서 선택하세요." sqref="B2:B501"><formula1>MaterialCategories</formula1></dataValidation></dataValidations></worksheet>',
      'xl/worksheets/sheet2.xml':'<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>$categoryRows</sheetData></worksheet>',
    };
    final zip=Archive();
    for(final e in files.entries){final bytes=utf8.encode(e.value);zip.addFile(ArchiveFile(e.key,bytes.length,bytes));}
    return Uint8List.fromList(ZipEncoder().encode(zip)!);
  }
  static Iterable<XmlElement> nodes(XmlNode n,String name)=>n.descendants.whereType<XmlElement>().where((e)=>e.name.local==name);
  static String attr(XmlElement e,String name)=>e.attributes.where((a)=>a.name.local==name).map((a)=>a.value).firstOrNull??'';
  static String resolve(String base,String target){
    final parts=<String>[];
    for(final p in (target.startsWith('/')?target.substring(1):base+target).split('/')){
      if(p=='..'){if(parts.isEmpty)throw FormatException('잘못된 경로');parts.removeLast();}
      else if(p.isNotEmpty&&p!='.')parts.add(p);
    }
    return parts.join('/');
  }
  static List<MaterialExcelRow> parse(Uint8List bytes){
    if(bytes.length>30*1024*1024)throw FormatException('엑셀 최대 30MB');
    final zip=ZipDecoder().decodeBytes(bytes);
    if(zip.files.fold<int>(0,(n,f)=>n+f.size)>100*1024*1024)throw FormatException('압축 해제 용량 초과');
    Uint8List read(String path){
      final f=zip.findFile(path);
      if(f==null)throw FormatException('파일 구성 누락: $path');
      return Uint8List.fromList(f.content as List<int>);
    }
    XmlDocument doc(String path)=>XmlDocument.parse(utf8.decode(read(path)));
    Map<String,String> rel(String path)=>{for(final e in nodes(doc(path),'Relationship')) attr(e,'Id'):attr(e,'Target')};
    final book=doc('xl/workbook.xml');
    final sheet=nodes(book,'sheet').first;
    final sheetPath=resolve('xl/',rel('xl/_rels/workbook.xml.rels')[attr(sheet,'id')]!);
    final worksheet=doc(sheetPath);
    final strings=zip.findFile('xl/sharedStrings.xml')==null?<String>[]:nodes(doc('xl/sharedStrings.xml'),'si').map((e)=>nodes(e,'t').map((t)=>t.innerText).join()).toList();
    final images=<int,Uint8List>{};
    final mimes=<int,String>{};
    String relationships(String path){final i=path.lastIndexOf('/');return '${path.substring(0,i+1)}_rels/${path.substring(i+1)}.rels';}
    String folder(String path)=>path.substring(0,path.lastIndexOf('/')+1);
    for(final drawing in nodes(worksheet,'drawing')){
      final dp=resolve(folder(sheetPath),rel(relationships(sheetPath))[attr(drawing,'id')]!);
      final links=rel(relationships(dp));
      for(final anchor in doc(dp).rootElement.childElements){
        final from=nodes(anchor,'from').firstOrNull;
        final blip=nodes(anchor,'blip').firstOrNull;
        if(blip==null)continue;
        if(from==null)throw FormatException('셀에 고정되지 않은 이미지');
        final row=int.parse(nodes(from,'row').first.innerText)+1;
        final col=int.parse(nodes(from,'col').first.innerText);
        if(col!=0||row<2||images.containsKey(row))throw FormatException('$row행: A열에 이미지 한 장만 삽입하세요.');
        final path=resolve(folder(dp),links[attr(blip,'embed')]!);
        final ext=path.split('.').last.toLowerCase();
        final mime={'jpg':'image/jpeg','jpeg':'image/jpeg','png':'image/png','webp':'image/webp'}[ext];
        final data=read(path);
        if(mime==null||data.length>5242880)throw FormatException('$row행: 지원 이미지 형식 또는 5MB 제한 확인');
        images[row]=data;mimes[row]=mime;
      }
    }
    if(zip.files.any((f)=>f.name.contains('richData/')))throw FormatException('셀 안에 배치된 그림 대신 셀 위에 배치된 그림을 사용하세요.');
    final result=<MaterialExcelRow>[];
    bool header=false;
    for(final row in nodes(worksheet,'row')){
      final n=int.parse(attr(row,'r'));
      final cells=<String,String>{};
      for(final c in nodes(row,'c')){
        final col=attr(c,'r').replaceAll(RegExp(r'[0-9]'),'');
        if(nodes(c,'f').isNotEmpty)throw FormatException('$n행: 수식 대신 값을 입력하세요.');
        var v=nodes(c,'v').firstOrNull?.innerText??'';
        if(attr(c,'t')=='s')v=strings[int.parse(v)];
        if(attr(c,'t')=='inlineStr')v=nodes(c,'t').map((t)=>t.innerText).join();
        cells[col]=v.trim();
      }
      if(n==1){for(var i=0;i<headers.length;i++){if(cells[String.fromCharCode(65+i)]!=headers[i])throw FormatException('엑셀 양식의 열 제목을 확인하세요.');}header=true;continue;}
      if(cells.values.every((v)=>v.isEmpty)&&!images.containsKey(n))continue;
      final p={'category':cells['B']??'','제조사':cells['C']??'','품목':cells['D']??'','제품명 / 모델번호':cells['E']??'','규격':cells['F']??'','비고':cells['G']??''};
      if(p.values.take(4).any((v)=>v.isEmpty))throw FormatException('$n행: 카테고리, 제조사, 제품명, 모델번호 필수');
      for(final e in p.entries){
        final limit=e.key=='규격'||e.key=='비고'?500:e.key=='category'?40:120;
        if(e.value.length>limit)throw FormatException('$n행: ${e.key} 최대 $limit자');
      }
      result.add(MaterialExcelRow(n,p,images[n],mimes[n]));
    }
    if(!header||result.isEmpty||result.length>500)throw FormatException('양식 및 등록 건수(1~500)를 확인하세요.');
    if(images.keys.any((n)=>!result.any((r)=>r.number==n)))throw FormatException('제품 행 없는 이미지');
    return result;
  }
}
