import 'package:flutter/material.dart';

class ExpenseAccountingStyle {
  static Color background(Map<String,dynamic> row) {
    if(row['paid']==true) return const Color(0xFFF4CA59);
    switch(row['accounting_color']){
      case 'black': return const Color(0xFFAEB5B4);
      case 'gray': return const Color(0xFFD5D8DA);
      case 'blue': return const Color(0xFFA9C9EF);
      case 'yellow': return const Color(0xFFFFE38A);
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
