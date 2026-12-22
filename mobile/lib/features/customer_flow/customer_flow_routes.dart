import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/feature_routes.dart';
import '../../app/route_paths.dart';
import '../../shared/widgets/sign_in_gate.dart';
import 'customer_flow_paths.dart';
import 'presentation/booking_screen.dart';
import 'presentation/my_requests_screen.dart';
import 'presentation/review_screen.dart';

/// Separador "Pedidos" do cliente e ecrãs da marcação (por cima do shell).
final customerFlowRoutes = FeatureRoutes(
  routes:
      (rootKey) => [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: bookingRoutePattern,
          builder:
              (context, state) =>
                  BookingScreen(bookingId: state.pathParameters['bookingId']!),
          routes: [
            GoRoute(
              parentNavigatorKey: rootKey,
              path: bookingReviewRoutePattern,
              builder:
                  (context, state) => ReviewScreen(
                    bookingId: state.pathParameters['bookingId']!,
                  ),
            ),
          ],
        ),
      ],
  tabs: [
    ShellTab(
      feature: 'customer_flow',
      id: 'requests',
      roles: {ShellRole.customer},
      order: 10,
      label: (l10n) => l10n.customer_flow_tab,
      icon: Icons.assignment_outlined,
      selectedIcon: Icons.assignment,
      rootPath: myRequestsPath,
      routes: [
        GoRoute(
          path: myRequestsPath,
          builder:
              (context, state) => SignInGate(
                title: (l10n) => l10n.customer_flow_tab,
                child: const MyRequestsScreen(),
              ),
        ),
      ],
    ),
  ],
);
