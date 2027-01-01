import 'package:directbite/app/core/utils/photo_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('photos open only as large as their place needs', (tester) async {
    late BuildContext context;
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
    );
    expect(PhotoSize.widthFor(context, width: 60, height: 60), 400);
    expect(PhotoSize.widthFor(context, width: 224, height: 118), 800);
    // The full width of the screen when no size is given.
    expect(PhotoSize.widthFor(context), 1200);
    expect(PhotoSize.widthFor(context, width: double.infinity), 1200);
  });

  test('only Unsplash photos are asked for in another size', () {
    final small = Uri.parse(
      PhotoSize.url('https://images.unsplash.com/photo-1?ixid=a&w=6000', 400),
    );
    expect(small.path, '/photo-1');
    expect(small.queryParameters['w'], '400');
    expect(small.queryParameters['ixid'], 'a');
    const own = 'https://example.supabase.co/storage/v1/photo.jpg?t=1';
    expect(PhotoSize.url(own, 400), own);
    expect(PhotoSize.url('', 400), '');
  });
}
