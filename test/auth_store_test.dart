import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/order_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('secure session survives storage recreation until logout', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = SecureSession();
    expect(await storage.hasAccessToken(), false);
    await storage.persistSession('session');
    expect(await const SecureSession().accessToken(), 'session');
    await storage.removePersistedSession();
    expect(await storage.hasAccessToken(), false);
  });
  test('history restores server prices and drink options', () {
    final receipt = OrderReceipt.fromJson({
      'number': 2,
      'stamps': 3,
      'total': 900,
      'discount': 0,
      'created_at': '2026-12-01T00:00:00Z',
      'items': [
        {
          'title': 'Espresso',
          'milk': 'None',
          'size': 'Single',
          'syrup': 'None',
        },
      ],
    });
    expect(receipt.items, ['Espresso / Single']);
    expect(receipt.total, 900.0);
  });
}
