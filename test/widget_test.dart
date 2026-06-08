import 'package:flutter_test/flutter_test.dart';
// Senin projenin ana dosyası
import 'package:cop_toplama/main.dart';

void main() {
  testWidgets('SmartBin UI Baslatma Testi', (WidgetTester tester) async {
    // 1. Eski MyApp yerine yeni oluşturduğumuz SmartBinApp'i başlatıyoruz
    await tester.pumpWidget(const SmartBinApp());

    // 2. Uygulama açıldığında ekranda robotumuzun isminin yazdığını doğruluyoruz
    expect(find.text('SMARTBIN-BOT'), findsOneWidget);

    // (Eski sayaç testlerini ve + butonunu arayan kodları sildik çünkü artık öyle bir butonumuz yok)
  });
}