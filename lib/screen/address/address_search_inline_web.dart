// lib/screen/address/address_search_inline_web.dart
// ===================================================================
// AddressSearchInlineWeb
// - 카카오 주소검색을 웹에서 "인라인 iframe"으로 표시
// - postMessage(JSON) 수신 후 onSelected 콜백 호출
//
// ✅ 수정1차(정리):
// 1) viewType 충돌 방지용 고유 값으로 변경
// 2) origin 체크 훅 추가(같은 도메인 기준; 필요 시 활성화)
// 3) mounted 체크 + postFrameCallback 유지
// ===================================================================

import 'dart:convert';
import 'dart:html' as html; // 웹 전용
import 'dart:ui_web' as ui; // view factory

import 'package:flutter/material.dart';

class AddressSearchInlineWeb extends StatefulWidget {
  final void Function(String address, String buildingName) onSelected;

  const AddressSearchInlineWeb({
    super.key,
    required this.onSelected,
  });

  @override
  State<AddressSearchInlineWeb> createState() => _AddressSearchInlineWebState();
}

class _AddressSearchInlineWebState extends State<AddressSearchInlineWeb> {
  // ✅ viewType 고유화(다른 HtmlElementView와 충돌 방지)
  static const String _viewType = 'hoho-kakao-postcode-inline';

  // ✅ view factory는 앱 라이프사이클에서 1회만 등록
  static bool _viewRegistered = false;

  html.EventListener? _listener;

  @override
  void initState() {
    super.initState();

    _registerViewFactoryOnce();
    _attachMessageListener();
  }

  void _registerViewFactoryOnce() {
    if (_viewRegistered) return;

    try {
      ui.platformViewRegistry.registerViewFactory(
        _viewType,
            (int viewId) {
          final iframe = html.IFrameElement()
            ..src = '/kakao_postcode.html'
            ..style.border = '0'
            ..style.width = '100%'
            ..style.height = '100%';
          return iframe;
        },
      );
      _viewRegistered = true;
    } catch (_) {
      // 이미 등록되어 있거나(핫리로드 포함) 예외가 나도, 재시도하지 않음
      _viewRegistered = true;
    }
  }

  void _attachMessageListener() {
    _listener = (html.Event e) {
      try {
        final me = e as html.MessageEvent;

        // ✅ (선택) 보안: origin 체크 (같은 도메인에서만 허용)
        // - 필요 시 아래 주석 해제해서 사용하세요.
        // final origin = (me.origin ?? '').toString();
        // if (origin.isEmpty) return;
        // if (!origin.contains(html.window.location.host ?? '')) return;

        final data = me.data;
        if (data is! String) return;

        final obj = jsonDecode(data);
        if (obj is! Map) return;

        if (obj['type'] != 'kakao-postcode-result') return;

        final address = (obj['address'] ?? '').toString();
        final building = (obj['buildingName'] ?? '').toString();

        if (!mounted) return;

        // ✅ 같은 프레임에서 setState/네비게이션 유발 방지: 다음 프레임으로 미룸
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          widget.onSelected(address, building);
        });
      } catch (_) {
        // 안전 무시
      }
    };

    html.window.addEventListener('message', _listener);
  }

  @override
  void dispose() {
    if (_listener != null) {
      html.window.removeEventListener('message', _listener);
      _listener = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const HtmlElementView(viewType: _viewType);
  }
}
