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
  EstimateDraft? draftOverride,
}) async {
  try {
    final headerData = await EstimateDatabase.read(estimateId);
    final draft = draftOverride ?? EstimateDraft(headerData['estimateLines'] ?? const []);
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

    // 수량이 있는 항목이 하나라도 있는 카테고리는 제외 항목이 있더라도 무조건 PDF에 표시
    final selectedGroups = draft.groups.entries
        .where((g) => g.value.any((l) => l.quantity > 0 || l.baseQuantity != null && l.deltaAmount != 0))
        .toList();

    // 세부견적 섹션들 HTML (공식 HOHO ERP 양식: 번호, 소분류, 설명, 단위, 단가(원), 물량(수량), 금액(원). 제외 항목도 포함되되 [제외] 표기 및 0원 처리)
    String detailsHtml = '';
    int groupIndex = 1;
    for (final group in selectedGroups) {
      final subtotal = draft.subtotal(group.key);
      final lines = group.value.where((l) => l.quantity > 0 || l.baseQuantity != null && l.deltaAmount != 0).toList();
      if (lines.isEmpty) continue;

      detailsHtml += '''
        <div class="category-section">
          <div class="category-title">${groupIndex++}. ${group.key}</div>
          <table class="detail-table">
            <thead>
              <tr>
                <th style="width: 5%;">번호</th>
                <th style="width: ${customerMode ? '50%' : '26%'};">소분류</th>
                <th style="width: ${customerMode ? '25%' : '25%'};">설명</th>
                ${customerMode ? '' : '<th style="width: 11%;">단위</th><th style="width: 13%;" class="right">단가(원)</th><th style="width: 6%;" class="center">수량</th>'}
                <th style="width: ${customerMode ? '14%' : '14%'};" class="right">금액(원)</th>
              </tr>
            </thead>
            <tbody>
      ''';

      int lineNum = 1;
      for (final l in lines) {
        String badgeHtml = '';
        if (l.isExcluded) {
          badgeHtml = '<span style="background: #FEE2E2; color: #991B1B; padding: 2px 5px; border-radius: 3px; font-size: 9px; font-weight: bold; margin-right: 6px;">제외</span>';
        } else if (l.isAdditional) {
          badgeHtml = '<span style="background: #285B51; color: #fff; padding: 2px 5px; border-radius: 3px; font-size: 9px; font-weight: bold; margin-right: 6px;">추가</span>';
        }

        final isNeg = l.amount < 0 || l.price < 0;
        final nameStyle = l.isExcluded
            ? 'color: #687873; text-decoration: line-through;'
            : (l.isAdditional ? 'color: #285B51; font-weight: bold;' : (isNeg ? 'color: #DC2626; font-weight: bold;' : ''));
        final amountStyle = l.isExcluded
            ? 'color: #687873; text-decoration: line-through;'
            : (isNeg ? 'color: #DC2626 !important; font-weight: bold;' : nameStyle);

        detailsHtml += '''
          <tr style="${l.isAdditional ? 'background: #EAF0EE;' : (l.isExcluded ? 'background: #F5F8F7;' : '')}">
            <td class="center nowrap">${lineNum++}</td>
            <td class="item-name" style="$nameStyle">${badgeHtml}${l.name.isEmpty ? '직접 입력' : l.name}</td>
            <td class="item-desc" style="${l.isExcluded ? 'color: #687873; text-decoration: line-through;' : ''}">${l.description.isEmpty ? '-' : l.description}</td>
            ${customerMode ? '' : '<td class="center nowrap" style="' + (l.isExcluded ? 'color: #687873;' : '') + '">' + (l.unit.isEmpty ? '-' : l.unit) + '</td><td class="right nowrap" style="$amountStyle">${won(l.price)}</td><td class="center nowrap" style="$nameStyle">${l.isExcluded && l.baseQuantity == null ? '제외' : '${l.quantity}'}</td>'}
            <td class="right nowrap" style="$amountStyle">${won(l.amount) + l.deltaLabel}</td>
          </tr>
        ''';
      }

      detailsHtml += '''
              <tr class="subtotal-row">
                <td colspan="${customerMode ? 3 : 6}" class="right"><b>총합 (${group.key})</b></td>
                <td class="right nowrap ${subtotal < 0 ? 'neg-total' : ''}"><b>${won(subtotal)}</b></td>
              </tr>
            </tbody>
          </table>
        </div>
      ''';
    }

    final totalKor = draft.total == draft.total.truncate() && draft.total >= 0 ? numberToKoreanWords(draft.total.toInt()) : won(draft.total).replaceAll('원', '');

    final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>$customerName님 인테리어 견적서 (${customerMode ? '고객용' : '매니저용'})</title>
<style>
  @page { size: A4; margin: 8mm; }
  * { box-sizing: border-box; }
  body { font-family: 'Malgun Gothic', 'Apple SD Gothic Neo', sans-serif; margin: 0; color: #202826; background: #f0f4f3; font-size: 12px; line-height: 1.45; }
  .toolbar { position: fixed; inset: 0 0 auto; min-height: 48px; background: #285b51; color: #fff; display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 8px; padding: 8px 18px; z-index: 1000; }
  .toolbar-title { font-size: 13px; font-weight: 600; }
  .toolbar-buttons button { background: #fff; color: #285b51; border: 1px solid #fff; padding: 6px 12px; margin-left: 5px; font-size: 12px; font-weight: 600; border-radius: 5px; cursor: pointer; }
  .toolbar-buttons button.secondary { background: transparent; color: #fff; border-color: #a9c1ba; }
  .toolbar-buttons button:hover { opacity: .85; }
  .sheet-container { padding: 62px 12px 24px; display: flex; justify-content: center; }
  .sheet { width: 202mm; max-width: 100%; background: #fff; padding: 7mm 8mm; border: 1px solid #dde5e3; border-radius: 6px; box-shadow: 0 2px 10px rgba(32,40,38,.06); }
  .header-top { display: flex; justify-content: space-between; align-items: baseline; gap: 12px; margin-bottom: 9px; }
  .header-title { font-size: 21px; font-weight: 700; color: #285b51; }
  .header-subtitle { font-size: 11px; color: #52645f; text-align: right; }
  .divider { border: 0; border-top: 1px solid #9db5ae; margin: 0 0 10px; }
  .divider-sub { border: 0; border-top: 1px solid #dde5e3; margin: 9px 0; }
  .three-col-table { width: 100%; border-collapse: collapse; table-layout: fixed; }
  .three-col-table td { vertical-align: top; width: 33.33%; padding: 0 10px; font-size: 11px; line-height: 1.55; overflow-wrap: anywhere; }
  .three-col-table td:first-child { padding-left: 0; }
  .three-col-table td:last-child { padding-right: 0; }
  .three-col-table td + td { border-left: 1px solid #dde5e3; }
  .col-title { font-weight: 700; font-size: 12px; margin-bottom: 4px; color: #285b51; }
  .col-content { color: #35433f; }
  .total-banner { display: flex; justify-content: space-between; align-items: center; gap: 10px; padding: 9px 12px; margin-bottom: 10px; background: #eaf0ee; border: 1px solid #dde5e3; border-radius: 5px; }
  .total-banner-left { font-size: 14px; font-weight: 700; color: #285b51; }
  .total-banner-right { text-align: right; }
  .total-num { font-size: 24px; font-weight: 700; color: #285b51; font-variant-numeric: tabular-nums; }
  .total-kor { font-size: 10px; color: #52645f; }
  .category-section { margin-bottom: 10px; }
  .category-title { font-size: 13px; font-weight: 700; margin-bottom: 4px; color: #285b51; break-after: avoid; }
  .detail-table { width: 100%; border-collapse: collapse; table-layout: auto; }
  .detail-table th, .detail-table td { border: 1px solid #dde5e3; padding: 4px 6px; font-size: 11px; line-height: 1.45; }
  .detail-table th { background: #285b51; color: #fff; text-align: left; font-weight: 600; white-space: nowrap; }
  .detail-table td.item-name, .detail-table td.item-desc { white-space: normal; word-break: keep-all; overflow-wrap: anywhere; }
  .nowrap { white-space: nowrap !important; }
  .right { text-align: right !important; font-variant-numeric: tabular-nums; }
  .center { text-align: center !important; }
  .subtotal-row { background: #eaf0ee; font-weight: 700; color: #285b51; }
  .neg-total { color: #b42318 !important; }
  .footer-notes { margin-top: 12px; font-size: 11px; color: #52645f; border-top: 1px solid #dde5e3; padding-top: 8px; }
  .footer-notes ul { padding-left: 16px; margin: 4px 0 0; }
  .footer-notes li { margin-bottom: 2px; }
  @media print {
    .toolbar { display: none !important; }
    body { background: #fff; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
    .sheet-container { padding: 0; display: block; }
    .sheet { box-shadow: none; border: 0; border-radius: 0; width: 100%; max-width: none; padding: 0; }
    thead { display: table-header-group; }
    tr, .total-banner { break-inside: avoid; }
    .detail-table th { background: #285b51; color: #fff; }
  }
</style>
</head>
<body>
  <div class="toolbar">
    <div class="toolbar-title">HOHO ERP - 인테리어 견적서 미리보기 (${customerMode ? '고객용' : '매니저용'})</div>
    <div class="toolbar-buttons">
      <button onclick="window.print()">PDF 다운로드 / 인쇄</button>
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
            <div class="col-title">공급업체 정보</div>
            <div class="col-content">
              <b>동그라미하우스㈜</b><br>
              173-88-01038<br>
              대구 수성구 알파시티1로31길 18 2~3층<br>
              1670-2267<br>
              ohouse@ohouse.kr
            </div>
          </td>
          <td>
            <div class="col-title">견적 정보</div>
            <div class="col-content">
              견적서 발행일 : ${DateTime.now().toLocal().toIso8601String().split('T').first}<br>
              견적번호 : EST-${estimateId.substring(0, estimateId.length > 8 ? 8 : estimateId.length).toUpperCase()}<br>
              담당 매니저명 : $managerName<br>
              매니저 연락처 : $managerPhone
            </div>
          </td>
          <td>
            <div class="col-title">고객 및 현장 정보</div>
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
        <div class="total-banner-left">총 견적금액 (VAT 포함)</div>
        <div class="total-banner-right">
          <div class="total-num" style="${draft.total < 0 ? 'color: #DC2626;' : ''}">${won(draft.total)}</div>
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
