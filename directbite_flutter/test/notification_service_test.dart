import 'package:directbite/app/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NotificationService.orderIdFrom', () {
    test('reads the order ID directly', () {
      expect(
        NotificationService.orderIdFrom({'order_id': 'order-123'}),
        'order-123',
      );
    });

    test('reads an order ID from encoded metadata', () {
      expect(
        NotificationService.orderIdFrom({
          'metadata': '{"orderId":"order-456"}',
        }),
        'order-456',
      );
    });

    test('returns null when no order ID is present', () {
      expect(
        NotificationService.orderIdFrom({'message': 'Order updated'}),
        isNull,
      );
    });
  });
}
