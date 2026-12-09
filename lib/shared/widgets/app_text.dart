import 'package:material_ui/material_ui.dart' as ui;

import '../../core/localization/translator.dart';

class Text extends ui.StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.softWrap,
  });

  final String data;
  final ui.TextStyle? style;
  final ui.TextAlign? textAlign;
  final ui.TextOverflow? overflow;
  final int? maxLines;
  final bool? softWrap;

  @override
  ui.Widget build(ui.BuildContext context) {
    return ui.Text(
      tr(data),
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      softWrap: softWrap,
    );
  }
}
