class MedicineOptions {
  MedicineOptions._();

  static const String strip = 'Strip';
  static const String bottle = 'Bottle';
  static const String tube = 'Tube';
  static const String vial = 'Vial/Ampoule';
  static const String box = 'Box';
  static const String piece = 'Piece';

  static const int defaultTabletsPerStrip = 10;

  static const List<String> soldAs = [strip, bottle, tube, vial, box, piece];

  static const List<String> categories = [
    'Tablet',
    'Capsule',
    'Syrup',
    'Injection',
    'Cream / Ointment',
    'Drops',
    'Inhaler',
    'Other',
  ];
}
