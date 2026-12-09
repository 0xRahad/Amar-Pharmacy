import 'bn_strings.dart';

enum AppLanguage {
  english('en', 'English'),
  bangla('bn', 'বাংলা');

  const AppLanguage(this.code, this.label);

  final String code;
  final String label;

  static AppLanguage fromCode(String? code) => AppLanguage.values.firstWhere(
    (language) => language.code == code,
    orElse: () => AppLanguage.english,
  );
}

class Translator {
  Translator._();

  static AppLanguage language = AppLanguage.english;

  static String translate(String text) {
    if (language == AppLanguage.english) return text;
    return bnStrings[text] ?? text;
  }
}

String tr(String text) => Translator.translate(text);
