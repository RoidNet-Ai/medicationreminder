import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('the app can localise Arabic, not only English', () {
    // The blank-screen bug this guards against: Arabic declared as a supported
    // locale while the material delegate only supports English.
    expect(GlobalMaterialLocalizations.delegate.isSupported(const Locale('ar')), isTrue);
    expect(GlobalMaterialLocalizations.delegate.isSupported(const Locale('en')), isTrue);
  });
}
