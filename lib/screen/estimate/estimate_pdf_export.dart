import 'dart:html' as html;
import 'estimate_amount.dart';
import 'estimate_database.dart';

String numberToKoreanWords(int n) {
  if (n == 0) return '영';
  const units = ['', '만', '억', '조'];
  const digits = ['', '일', '이', '삼', '사', '오', '육', '칠', '팔', '구'];
  const smallUnits = ['', '십', '백', '천'];

  String convert4(int num) {
    String res = '';
    int d = 0;
    while (num > 0) {
      int rem = num % 10;
      if (rem > 0) {
        res = digits[rem] + smallUnits[d] + res;
      }
      num ~/= 10;
      d++;
    }
    return res;
  }

  String result = '';
  int unitIdx = 0;
  while (n > 0) {
    int rem = n % 10000;
    if (rem > 0) {
      result = convert4(rem) + units[unitIdx] + result;
    }
    n ~/= 10000;
    unitIdx++;
  }
  return result;
}

Future<void> openEstimatePdfWindow({
  required String estimateId,
  required bool customerMode,
}) async {
  try {
    final headerData = await EstimateDatabase.read(estimateId);
    final lines = headerData['estimateLines'] ?? const [];
    final draft = EstimateDraft(lines);
    EstimateManager? estManager;
    final managerId = headerData['managerId']?.toString();
    if (managerId != null && managerId.isNotEmpty) {
      final managers = await EstimateDatabase.managers();
      estManager = managers.where((m) => m.id == managerId).firstOrNull;
    }

    final customerName = headerData['customerName']?.toString() ?? '';
    final phone = headerData['phone']?.toString() ??
        headerData['phone1']?.toString() ??
        '';
    final address = headerData['address']?.toString() ??
        '${headerData['address1'] ?? ''} ${headerData['address2'] ?? ''}'.trim();
    final area = headerData['area']?.toString() ?? '';
    final startDate = headerData['startDate']?.toString() ?? '미정';
    final endDate = headerData['endDate']?.toString() ?? '미정';
    final managerName =
        estManager?.name ?? headerData['managerName']?.toString() ?? '';
    final managerPhone = headerData['managerPhone']?.toString() ?? '010-0000-0000';

    final selectedGroups = draft.groups.entries
        .where((g) => draft.subtotal(g.key) > 0)
        .toList();

    // 세부견적 섹션들 HTML
    String detailsHtml = '';
    int groupIndex = 1;
    for (final group in selectedGroups) {
      final subtotal = draft.subtotal(group.key);
      final lines = group.value.where((l) => l.quantity > 0).toList();

      detailsHtml += '''
        <div class="category-section">
          <div class="category-title">${groupIndex++}. ${group.key}</div>
          <table class="detail-table">
            <thead>
              <tr>
                <th style="width: 8%;">번호</th>
                <th style="width: ${customerMode ? '62%' : '38%'};">소분류</th>
                ${customerMode ? '' : '<th style="width: 10%;">단위</th><th style="width: 14%;" class="right">단가</th><th style="width: 8%;" class="center">수량</th>'}
                <th style="width: ${customerMode ? '30%' : '22%'};" class="right">금액(원)</th>
              </tr>
            </thead>
            <tbody>
      ''';

      int lineNum = 1;
      for (final l in lines) {
        detailsHtml += '''
          <tr>
            <td class="center">${lineNum++}</td>
            <td class="item-name">${l.name.isEmpty ? '직접 입력' : l.name}</td>
            ${customerMode ? '' : '<td class="center">${l.unit}</td><td class="right">${won(l.price)}</td><td class="center">${l.quantity}</td>'}
            <td class="right">${won(l.amount)}</td>
          </tr>
        ''';
      }

      detailsHtml += '''
              <tr class="subtotal-row">
                <td colspan="${customerMode ? 2 : 5}" class="right"><b>총합 (${group.key})</b></td>
                <td class="right"><b>${won(subtotal)}</b></td>
              </tr>
            </tbody>
          </table>
        </div>
      ''';
    }

    final totalKor = numberToKoreanWords(draft.total);

    final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>$customerName님 인테리어 견적서 (${customerMode ? '고객용' : '매니저용'})</title>
<style>
  @page { size: A4; margin: 15mm; }
  body { font-family: 'Malgun Gothic', 'Apple SD Gothic Neo', sans-serif; margin: 0; padding: 0; color: #111; background: #e9ecef; font-size: 13px; line-height: 1.4; }
  
  /* Top Toolbar */
  .toolbar { position: fixed; top: 0; left: 0; right: 0; height: 60px; background: #212529; color: #fff; display: flex; align-items: center; justify-content: space-between; padding: 0 30px; z-index: 1000; box-shadow: 0 2px 6px rgba(0,0,0,0.2); }
  .toolbar-title { font-size: 16px; font-weight: bold; letter-spacing: 1px; }
  .toolbar-buttons button { background: #0d6efd; color: #fff; border: none; padding: 8px 16px; margin-left: 8px; font-size: 13px; font-weight: bold; border-radius: 4px; cursor: pointer; }
  .toolbar-buttons button.secondary { background: #6c757d; }
  .toolbar-buttons button:hover { opacity: 0.9; }

  /* Sheet Container */
  .sheet-container { padding-top: 85px; padding-bottom: 40px; display: flex; justify-content: center; }
  .sheet { width: 190mm; background: #fff; padding: 15mm; box-sizing: border-box; box-shadow: 0 4px 12px rgba(0,0,0,0.15); border-radius: 4px; }
  
  /* Header Layout */
  .header-top { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 15px; }
  .header-title { font-size: 24px; font-weight: bold; color: #000; }
  .header-subtitle { font-size: 13px; color: #444; }
  
  .divider { border: none; border-top: 1.5px solid #000; margin: 0 0 18px 0; }
  .divider-sub { border: none; border-top: 1px dashed #cbd5e1; margin: 18px 0; }

  /* Three Column Info Section */
  .three-col-table { width: 100%; border-collapse: collapse; margin-bottom: 5px; }
  .three-col-table td { vertical-align: top; width: 33.33%; padding: 0 10px; font-size: 12px; line-height: 1.6; }
  .three-col-table td:first-child { padding-left: 0; }
  .three-col-table td:last-child { padding-right: 0; }
  
  .col-title { font-weight: bold; font-size: 13px; margin-bottom: 8px; color: #000; letter-spacing: 0.5px; }
  .col-content { color: #333; }

  /* Total Banner */
  .total-banner { display: flex; justify-content: space-between; align-items: center; padding: 10px 0; margin-bottom: 5px; }
  .total-banner-left { font-size: 18px; font-weight: bold; }
  .total-banner-right { text-align: right; }
  .total-num { font-size: 26px; font-weight: bold; color: #000; }
  .total-kor { font-size: 12px; color: #555; margin-top: 2px; }

  /* Category Section & Detail Table */
  .category-section { margin-bottom: 18px; }
  .category-title { font-size: 14px; font-weight: bold; margin-bottom: 6px; color: #334155; }
  
  .detail-table { width: 100%; border-collapse: collapse; margin-bottom: 10px; table-layout: fixed; }
  .info-table th, .info-table td,
  .detail-table th, .detail-table td { border: 1px dashed #cbd5e1; padding: 7px 8px; font-size: 12px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .detail-table th { background-color: #f8fafc; text-align: center; font-weight: bold; color: #334155; }
  .detail-table td.item-name { white-space: normal; overflow: visible; }
  
  .right { text-align: right; }
  .center { text-align: center; }
  .subtotal-row { background-color: #f8fafc; font-weight: bold; }
  
  .footer-notes { margin-top: 30px; font-size: 12px; color: #555; border-top: 1px dashed #cbd5e1; padding-top: 15px; }
  .footer-notes ul { padding-left: 20px; margin: 0; }
  .footer-notes li { margin-bottom: 4px; }
  
  @media print {
    .toolbar { display: none !important; }
    body { background: #fff; }
    .sheet-container { padding: 0; }
    .sheet { box-shadow: none; border-radius: 0; width: 100%; padding: 0; }
  }
</style>
</head>
<body>
  <div class="toolbar">
    <div class="toolbar-title">HOHO ERP - 인테리어 견적서 미리보기 (${customerMode ? '고객용' : '매니저용'})</div>
    <div class="toolbar-buttons">
      <button onclick="window.print()">📥 PDF 다운로드 / 인쇄</button>
      <button class="secondary" onclick="window.close()">✕ 창 닫기</button>
    </div>
  </div>

  <div class="sheet-container">
    <div class="sheet">
      <!-- Upper Header -->
      <div class="header-top">
        <div class="header-title">$customerName님 인테리어 견적서</div>
        <div class="header-subtitle">대구/경북 아파트 시공 No.1 동그라미하우스</div>
      </div>
      <hr class="divider">

      <!-- Three Column Info -->
      <table class="three-col-table">
        <tr>
          <td>
            <div class="col-title">PROVIDER INFO.</div>
            <div class="col-content">
              <b>동그라미하우스㈜</b><br>
              173-88-01038<br>
              대구 수성구 알파시티1로31길 18 2~3층<br>
              1670-2267<br>
              ohouse@ohouse.kr
            </div>
          </td>
          <td>
            <div class="col-title">ESTIMATE INFO.</div>
            <div class="col-content">
              견적일 : ${DateTime.now().toLocal().toIso8601String().split('T').first}<br>
              견적번호 : EST-${estimateId.substring(0, estimateId.length > 8 ? 8 : estimateId.length).toUpperCase()}<br>
              고객명 : $customerName 님<br>
              고객 연락처 : $phone<br>
              담당 매니저명 : $managerName<br>
              매니저 연락처 : $managerPhone
            </div>
          </td>
          <td>
            <div class="col-title">CLIENT.</div>
            <div class="col-content">
              고객명 : $customerName 님<br>
              주소 : $address<br>
              연락처 : $phone<br>
              면적 : ${area.isEmpty ? '-' : '$area평'}<br>
              시공 예정일 : $startDate ~ $endDate
            </div>
          </td>
        </tr>
      </table>
      <hr class="divider-sub">

      <!-- Total Banner -->
      <div class="total-banner">
        <div class="total-banner-left"><b>TOTAL</b> (VAT포함)</div>
        <div class="total-banner-right">
          <div class="total-num">${won(draft.total)}</div>
          <div class="total-kor">일금 $totalKor 원정</div>
        </div>
      </div>
      <hr class="divider">

      <!-- Detail Sections (세부견적) -->
      $detailsHtml

      <!-- Footer Notes -->
      <div class="footer-notes">
        <b>[특기사항 및 안내]</b>
        <ul>
          <li>본 견적은 실측 및 현장 상황에 따라 일부 변동될 수 있습니다.</li>
          <li>견적 유효기간은 발행일로부터 30일입니다.</li>
          <li>계약 및 공사 진행 관련 문의사항은 담당 매니저에게 연락 주시기 바랍니다.</li>
        </ul>
      </div>
    </div>
  </div>
</body>
</html>
    ''';

    final blob = html.Blob([htmlContent], 'text/html');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.window.open(url, 'EstimatePreview', 'width=1000,height=800,scrollbars=yes,resizable=yes');
  } catch (e) {
    print('Error opening estimate PDF window: $e');
  }
}
