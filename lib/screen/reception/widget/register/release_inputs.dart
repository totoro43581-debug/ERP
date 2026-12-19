part of '../../reception_register_screen_web.dart';

extension _ReleaseInputs on _ReceptionRegisterScreenWebState {
  void _releaseInputs() {
    // ✅ 공통 오버레이 닫기
    OverlayRegistry.closeAll();
    _popover.close();
    _singlePicker.close();
    _dateTimePicker.close();

    if (_popupListener != null) {
      html.window.removeEventListener('message', _popupListener);
      _popupListener = null;
    }

    _phone1.dispose();
    _phone2.dispose();
    _project.dispose();
    _addr1.dispose();
    _addr2.dispose();
    _area.dispose();
    _memo.dispose();
    _customerName.dispose();
    _contractNoController.dispose();

    // ✅ 수정4차(계약상세) 컨트롤러 dispose
    _totalSupply.dispose();
    _totalVat.dispose();
    _totalSum.dispose();

    _depositSupply.dispose();
    _depositVat.dispose();
    _depositSum.dispose();

    _startSupply.dispose();
    _startVat.dispose();
    _startSum.dispose();

    _mid1Supply.dispose();
    _mid1Vat.dispose();
    _mid1Sum.dispose();

    _mid2Supply.dispose();
    _mid2Vat.dispose();
    _mid2Sum.dispose();

    _finalSupply.dispose();
    _finalVat.dispose();
    _finalSum.dispose();
  }
}
