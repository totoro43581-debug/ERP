import 'package:flutter/material.dart';

class ExpenseAccountingStyle {
  static Color background(Map<String,dynamic> row) {
    if(row['paid']==true) return const Color(0xFFFFE8A3);
    switch(row['accounting_color']){
      case 'black': return const Color(0xFFE1E4E3);
      case 'gray': return const Color(0xFFF0F0F0);
      case 'blue': return const Color(0xFFE2EDF9);
      case 'yellow': return const Color(0xFFFFF5D4);
      default: return Colors.white;
    }
  }
  static String label(Map<String,dynamic> row){
    if(row['paid']==true)return '결제완료';
    switch(row['accounting_color']){
      case 'black':return '미정';
      case 'gray':return '현금예정';
      case 'blue':return '일용직';
      case 'yellow':return '송금예정';
      default:return '저장됨';
    }
  }
}
