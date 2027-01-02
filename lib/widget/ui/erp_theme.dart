import 'package:flutter/material.dart';
import '../../core/erp_typography.dart';
import 'ui_tokens.dart';

/// Shared ERP design system. Native Material widgets only: no external
/// graphics, runtime fonts, image downloads, or new package dependencies.
ThemeData buildErpTheme() {
  final scheme=ColorScheme.fromSeed(
    seedColor:UiTokens.primary,brightness:Brightness.light,
  ).copyWith(
    primary:UiTokens.primary,onPrimary:Colors.white,
    primaryContainer:UiTokens.selected,onPrimaryContainer:UiTokens.deep,
    secondary:UiTokens.primary,
    secondaryContainer:UiTokens.selected,onSecondaryContainer:UiTokens.deep,
    error:UiTokens.danger,onError:Colors.white,
    surface:UiTokens.surface,onSurface:UiTokens.text,onSurfaceVariant:UiTokens.subText,
    surfaceTint:Colors.transparent,surfaceContainer:Colors.white,
    surfaceContainerLow:Colors.white,surfaceContainerHighest:UiTokens.selected,
    outline:UiTokens.outline,outlineVariant:UiTokens.line,
  );
  final shape=RoundedRectangleBorder(borderRadius:BorderRadius.circular(UiTokens.controlRadius));
  final panel=RoundedRectangleBorder(borderRadius:BorderRadius.circular(UiTokens.panelRadius),
    side:const BorderSide(color:UiTokens.line));
  final border=OutlineInputBorder(
    borderRadius:BorderRadius.circular(UiTokens.controlRadius),
    borderSide:const BorderSide(color:UiTokens.line),
  );
  const buttonText=TextStyle(fontSize:13,fontWeight:FontWeight.w600);
  return ThemeData(
    useMaterial3:true,colorScheme:scheme,fontFamily:'Pretendard',textTheme:erpTypography,
    scaffoldBackgroundColor:Colors.white,
    dividerTheme:const DividerThemeData(color:UiTokens.line,thickness:1),
    iconTheme:const IconThemeData(color:UiTokens.subText,size:20),
    elevatedButtonTheme:ElevatedButtonThemeData(style:ElevatedButton.styleFrom(
      backgroundColor:UiTokens.primary,foregroundColor:Colors.white,
      elevation:0,shape:shape,textStyle:buttonText,
    )),
    filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(
      shape:shape,minimumSize:const Size(0,32),textStyle:buttonText,
    )),
    outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(
      shape:shape,minimumSize:const Size(0,32),
      side:const BorderSide(color:UiTokens.line),textStyle:buttonText,
    )),
    textButtonTheme:TextButtonThemeData(style:TextButton.styleFrom(shape:shape,textStyle:buttonText)),
    inputDecorationTheme:InputDecorationTheme(
      border:border,enabledBorder:border,
      focusedBorder:border.copyWith(borderSide:const BorderSide(color:UiTokens.primary,width:1.4)),
      disabledBorder:border.copyWith(borderSide:const BorderSide(color:UiTokens.line)),
      errorBorder:border.copyWith(borderSide:const BorderSide(color:UiTokens.danger)),
      focusedErrorBorder:border.copyWith(borderSide:const BorderSide(color:UiTokens.danger,width:1.4)),
      hintStyle:const TextStyle(color:UiTokens.subText,fontSize:13),
      labelStyle:const TextStyle(fontSize:13),
    ),
    dialogTheme:DialogThemeData(
      backgroundColor:Colors.white,surfaceTintColor:Colors.transparent,
      shape:panel,elevation:4,
      titleTextStyle:const TextStyle(fontFamily:'Pretendard',fontSize:18,fontWeight:FontWeight.w600,color:UiTokens.text),
      contentTextStyle:erpTypography.bodyMedium,
    ),
    popupMenuTheme:PopupMenuThemeData(color:Colors.white,surfaceTintColor:Colors.transparent,shape:panel,elevation:3),
    dropdownMenuTheme:const DropdownMenuThemeData(menuStyle:MenuStyle(backgroundColor:WidgetStatePropertyAll(Colors.white))),
    cardTheme:CardThemeData(color:Colors.white,surfaceTintColor:Colors.transparent,elevation:0,shape:panel),
    listTileTheme:ListTileThemeData(
      selectedColor:UiTokens.deep,selectedTileColor:UiTokens.selected,
      iconColor:UiTokens.subText,textColor:UiTokens.text,shape:shape,
    ),
    chipTheme:ChipThemeData(
      backgroundColor:Colors.white,selectedColor:UiTokens.selected,
      secondarySelectedColor:UiTokens.selected,
      disabledColor:UiTokens.bg,checkmarkColor:UiTokens.primary,
      side:const BorderSide(color:UiTokens.line),shape:shape,
      labelStyle:const TextStyle(fontSize:13,color:UiTokens.text),
    ),
    dataTableTheme:DataTableThemeData(
      headingRowColor:const WidgetStatePropertyAll(UiTokens.selected),
      headingTextStyle:const TextStyle(fontSize:13,fontWeight:FontWeight.w600,color:UiTokens.deep),
      dataTextStyle:const TextStyle(fontSize:13,color:UiTokens.text),
      dividerThickness:1,
    ),
    tooltipTheme:TooltipThemeData(
      decoration:BoxDecoration(color:UiTokens.deep,borderRadius:BorderRadius.circular(6)),
      textStyle:const TextStyle(fontSize:12,color:Colors.white),
    ),
  );
}
