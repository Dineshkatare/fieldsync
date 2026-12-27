/// Every address in the app, so screens don't build paths by hand.
abstract final class AppRoutes {
  static const inspections = '/inspections';
  static const newInspection = '$inspections/new';

  static String inspection(String id) =>
      '$inspections/${Uri.encodeComponent(id)}';
}
