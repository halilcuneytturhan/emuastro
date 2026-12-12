import 'package:emuastro/screens/premium.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fiyat metni aynı biçimde yeniden yazılır', () {
    expect(Store.formatLike('₺49,99', 49.99 * 12), '₺599,88');
    expect(Store.formatLike('₺449,99', 449.99 / 12), '₺37,50');
    expect(Store.formatLike('₺1.119,99', 1199.99), '₺1.199,99');
    expect(Store.formatLike('\$4.99', 1234.5), '\$1,234.50');
    expect(Store.formatLike('49,99 TL', 599.88), '599,88 TL');
  });
}
