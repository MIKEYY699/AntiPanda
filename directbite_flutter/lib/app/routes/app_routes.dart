abstract class AppRoutes {
  static const home = '/';
  static const menu = '/menu/:slug';
  static const orderSuccess = '/order-success';
  static const orders = '/orders';
  static const auth = '/auth';

  static String menuOf(String slug) => '/menu/$slug';
}
