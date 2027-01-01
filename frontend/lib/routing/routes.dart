class Routes {
  Routes._();

  static const publicHome = '/public';
  static const login = '/login';
  static const register = '/register';
  static const citizen = '/citizen';
  static const dispatcher = '/dispatcher';
  static const officer = '/officer';
  static const reportDetail = '/reports/:id';
  static const appearances = '/appearances';

  static String reportDetailPath(String id) => '/reports/$id';
}
