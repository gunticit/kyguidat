import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/admin_shell_screen.dart';
import '../../features/auth/presentation/auth_provider.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/chatbot/presentation/ai_chatbot_screen.dart';
import '../../features/consignments/domain/consignment.dart';
import '../../features/consignments/presentation/consignments_screen.dart';
import '../../features/consignments/presentation/create_edit_consignment_screen.dart';
import '../../features/consignments/presentation/my_consignment_detail_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/home/presentation/property_detail_screen.dart';
import '../../features/packages/presentation/packages_screen.dart';
import '../../features/payments/presentation/deposit_screen.dart';
import '../../features/payments/presentation/wallet_ledger_screen.dart';
import '../../features/profile/presentation/legal_document_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/support/presentation/create_ticket_screen.dart';
import '../../features/support/presentation/support_chat_screen.dart';
import '../../features/support/presentation/support_tickets_screen.dart';
import 'main_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRefresh = _AuthChangeNotifier(ref);

  final router = GoRouter(
    initialLocation: '/explore',
    refreshListenable: authRefresh,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final location = state.matchedLocation;
      final isAuthRoute = location == '/login' || location == '/register';
      final isAdmin = authState.isAuthenticated && (authState.user?.isAdmin ?? false);

      if (isAdmin) {
        if (location != '/admin') {
          return '/admin';
        }
        return null;
      }

      if (location.startsWith('/admin')) {
        return authState.isAuthenticated ? '/explore' : '/login';
      }

      if (authState.isAuthenticated && isAuthRoute) {
        final from = state.uri.queryParameters['from'];
        if (from != null && from.startsWith('/')) {
          return from;
        }
        return '/explore';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        redirect: (_, __) => '/explore',
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminShellScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(
          returnPath: state.uri.queryParameters['from'],
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => RegisterScreen(
          returnPath: state.uri.queryParameters['from'],
        ),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/consignments/new',
        builder: (context, state) => const CreateEditConsignmentScreen(),
      ),
      GoRoute(
        path: '/consignments/:id/edit',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          final extra =
              state.extra is Consignment ? state.extra as Consignment : null;
          return CreateEditConsignmentScreen(
            consignmentId: id,
            initialConsignment: extra,
          );
        },
      ),
      GoRoute(
        path: '/my-consignments/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          final extra =
              state.extra is Consignment ? state.extra as Consignment : null;
          return MyConsignmentDetailScreen(
            consignmentId: id,
            initialConsignment: extra,
          );
        },
      ),
      GoRoute(
        path: '/wallet/deposit',
        builder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return DepositScreen(initialTab: tab);
        },
      ),
      GoRoute(
        path: '/wallet/ledger',
        builder: (context, state) => const WalletLedgerScreen(),
      ),
      GoRoute(
        path: '/packages',
        builder: (context, state) => const PackagesScreen(),
      ),
      GoRoute(
        path: '/support',
        builder: (context, state) => const SupportTicketsScreen(),
      ),
      GoRoute(
        path: '/support/new',
        builder: (context, state) => const CreateTicketScreen(),
      ),
      GoRoute(
        path: '/support/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return SupportChatScreen(ticketId: id);
        },
      ),
      GoRoute(
        path: '/chatbot',
        builder: (context, state) => const AiChatbotScreen(),
      ),
      GoRoute(
        path: '/legal/privacy',
        builder: (context, state) =>
            const LegalDocumentScreen(type: LegalDocumentType.privacy),
      ),
      GoRoute(
        path: '/legal/terms',
        builder: (context, state) =>
            const LegalDocumentScreen(type: LegalDocumentType.terms),
      ),
      GoRoute(
        path: '/legal/account-deletion',
        builder: (context, state) =>
            const LegalDocumentScreen(type: LegalDocumentType.accountDeletion),
      ),
      GoRoute(
        path: '/property/:slug',
        builder: (context, state) {
          final slug = Uri.decodeComponent(state.pathParameters['slug'] ?? '');
          final extra =
              state.extra is Consignment ? state.extra as Consignment : null;
          return PropertyDetailScreen(
            slugOrId: slug,
            initialProperty: extra,
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(
            navigationShell: navigationShell,
            onCreateTap: () => _handleCreatePostTap(context, ref),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/consignments',
                builder: (context, state) => const ConsignmentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/wallet',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    authRefresh.dispose();
    router.dispose();
  });

  return router;
});

void _handleCreatePostTap(BuildContext context, Ref ref) {
  final isAuth = ref.read(authProvider).isAuthenticated;
  if (!isAuth) {
    context.push('/login?from=/consignments/new');
    return;
  }
  context.push('/consignments/new');
}

/// Bridges Riverpod auth status changes to GoRouter without recreating GoRouter.
class _AuthChangeNotifier extends ChangeNotifier {
  late final ProviderSubscription<AuthState> _sub;

  _AuthChangeNotifier(Ref ref) {
    _sub = ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.status != next.status ||
          prev?.user?.isAdmin != next.user?.isAdmin) {
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _sub.close();
    super.dispose();
  }
}
