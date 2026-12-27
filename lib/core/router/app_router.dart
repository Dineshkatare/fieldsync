import 'package:fieldsync/core/router/app_routes.dart';
import 'package:fieldsync/features/inspections/presentation/inspection_details_screen.dart';
import 'package:fieldsync/features/inspections/presentation/inspections_screen.dart';
import 'package:fieldsync/features/inspections/presentation/new_inspection_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Created once per app, because a new router would forget where the user is.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.inspections,
    routes: [
      GoRoute(
        path: AppRoutes.inspections,
        builder: (context, state) => const InspectionsScreen(),
        routes: [
          // Must come before ':id': the first match wins, so otherwise
          // "new" would be treated as an inspection id.
          GoRoute(
            path: 'new',
            builder: (context, state) => const NewInspectionScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) =>
                InspectionDetailsScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
