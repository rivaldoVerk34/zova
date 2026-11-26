import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/main_shell.dart';
import '../../features/feed/presentation/screens/feed_screen.dart';
import '../../features/discover/presentation/screens/discover_hub_screen.dart';
import '../../features/commerce/presentation/screens/explore_screen.dart';
import '../../features/commerce/presentation/screens/add_product_screen.dart';
import '../../features/payment/presentation/screens/wallet_screen.dart';
import '../../features/tontine/presentation/screens/tontine_detail_screen.dart';
import '../../features/commerce/presentation/screens/product_screen.dart';
import '../../features/commerce/presentation/screens/cart_screen.dart';
import '../../features/commerce/presentation/screens/orders_screen.dart';
import '../../features/commerce/presentation/screens/order_detail_screen.dart';
import '../../features/payment/presentation/screens/payment_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/live/presentation/screens/live_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/search/presentation/screens/search_screen.dart';
import '../../features/profile/presentation/screens/user_profile_screen.dart';
import '../../features/flash_sale/presentation/screens/flash_sale_screen.dart';
import '../../features/auction/presentation/screens/auction_screen.dart';
import '../../features/ambassador/presentation/screens/ambassador_screen.dart';
import '../../features/charities/presentation/screens/charities_screen.dart';
import '../../features/charities/presentation/screens/charity_detail_screen.dart';
import '../../features/tontine/presentation/screens/tontine_screen.dart';
import '../../features/impact/presentation/screens/impact_screen.dart';
import '../../features/creator/presentation/screens/creator_dashboard_screen.dart';
import '../../features/upload/presentation/screens/upload_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/messages/presentation/screens/messages_screen.dart';
import '../../features/upload/presentation/screens/video_promote_screen.dart';
import '../../../models/order.dart';
import '../../features/commerce/presentation/screens/checkout_screen.dart';
import '../../features/discover/presentation/screens/wheel_reward_screen.dart';
import '../../features/discover/presentation/screens/escrow_qr_scanner_screen.dart';
import '../../features/admin/presentation/screens/admin_disputes_screen.dart';
import '../../features/profile/presentation/screens/verification_request_screen.dart';
import '../../features/subscription/presentation/screens/premium_subscription_screen.dart';
import '../../features/messages/presentation/screens/assistant_entry_screen.dart';
import '../../features/commerce/presentation/screens/group_deal_screen.dart';
import '../../features/seller/presentation/screens/seller_pro_screen.dart';


class _AuthNotifier extends ChangeNotifier {
  _AuthNotifier(this._ref) {
    _ref.listen(authStateProvider, (_, __) => notifyListeners());
  }
  final Ref _ref;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final listenable = _AuthNotifier(ref);
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: listenable,
    redirect: (context, state) {
      final user = ref.read(authStateProvider);
      final loc  = state.matchedLocation;

      if (loc == '/splash')     return null;
      if (loc == '/onboarding') return null;
      if (loc == '/register')   return null;
      if (loc == '/forgot-password') return null;
      if (loc == '/otp')        return null;

      if (user == null && loc != '/login') return '/login';
      if (user != null && loc == '/login') return '/feed';

      return null;
    },
    routes: [
      GoRoute(path: '/splash',     builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/login',      builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register',   builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(path: '/otp',        builder: (_, s)  => OtpScreen(identifier: s.extra as String? ?? '')),
      ShellRoute(
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/feed',     builder: (_, __) => const FeedScreen()),
          GoRoute(path: '/explore',  builder: (_, __) => const ExploreScreen()),
          GoRoute(path: '/discover', builder: (_, __) => const DiscoverHubScreen()),
          GoRoute(path: '/live',     builder: (_, __) => const LiveScreen()),
          GoRoute(path: '/profile',  builder: (_, __) => const ProfileScreen()),
          GoRoute(path: '/messages', builder: (_, __) => const MessagesScreen()),
        ],
      ),
      GoRoute(path: '/product/add', builder: (_, __) => const AddProductScreen()),
      GoRoute(path: '/admin/disputes', builder: (_, __) => const AdminDisputesScreen()),
      GoRoute(path: '/product/:id', builder: (_, s) => ProductScreen(productId: s.pathParameters['id']!)),
      GoRoute(path: '/cart',          builder: (_, __) => const CartScreen()),
      GoRoute(path: '/orders',        builder: (_, __) => const OrdersScreen()),
      GoRoute(path: '/order/:id',     builder: (_, s) => OrderDetailScreen(orderId: s.pathParameters['id']!)),
      GoRoute(
        path: '/payment',
        builder: (_, s) => PaymentScreen(order: s.extra as Order),
      ),
      GoRoute(path: '/upload',        builder: (_, __) => const UploadScreen()),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
      GoRoute(path: '/user/:id', builder: (_, state) => UserProfileScreen(userId: state.pathParameters['id']!)),
      GoRoute(path: '/flash-sales', builder: (_, __) => const FlashSaleScreen()),
      GoRoute(path: '/auctions', builder: (_, __) => const AuctionsListScreen()),
      GoRoute(path: '/auction/:id', builder: (_, state) => AuctionDetailScreen(auctionId: state.pathParameters['id']!)),
      GoRoute(path: '/ambassador', builder: (_, __) => const AmbassadorScreen()),
      GoRoute(path: '/charities', builder: (_, __) => const CharitiesScreen()),
      GoRoute(path: '/charity/:id', builder: (_, state) => CharityDetailScreen(charityId: state.pathParameters['id']!)),
      GoRoute(path: '/tontines', builder: (_, __) => const TontineScreen()),
      GoRoute(path: '/tontine/:id', builder: (_, state) => TontineDetailScreen(tontineId: state.pathParameters['id']!)),
      GoRoute(path: '/impact', builder: (_, __) => const ImpactScreen()),
      GoRoute(path: '/wallet', builder: (_, __) => const WalletScreen()),
      GoRoute(path: '/creator',       builder: (_, __) => const CreatorDashboardScreen()),
      GoRoute(path: '/settings',      builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/checkout', builder: (_, __) => const CheckoutScreen()),
      GoRoute(path: '/rewards/wheel', builder: (_, __) => const WheelRewardScreen()),
      GoRoute(path: '/escrow/qr',     builder: (_, __) => const EscrowQrScannerScreen()),
      GoRoute(path: '/verification',  builder: (_, __) => const VerificationRequestScreen()),
      GoRoute(path: '/premium',       builder: (_, __) => const PremiumSubscriptionScreen()),
      GoRoute(path: '/assistant',     builder: (_, __) => const AssistantEntryScreen()),
      GoRoute(path: '/seller-pro',    builder: (_, __) => const SellerProScreen()),
      GoRoute(
        path: '/group-deal',
        builder: (_, state) {
          final extra = (state.extra as Map<String, dynamic>?) ?? {};
          return GroupDealScreen(
            productId: extra['productId'] as String? ?? (state.uri.queryParameters['productId'] ?? ''),
            existingDealId: extra['dealId'] as String?,
          );
        },
      ),
      GoRoute(
        path: '/promote',
        builder: (_, state) {
          final extra = (state.extra as Map<String, dynamic>?) ?? {};
          return VideoPromoteScreen(
            videoId: extra['videoId'] as String? ?? (state.uri.queryParameters['videoId'] ?? ''),
            videoThumbnail: extra['thumbnail'] as String?,
            videoTitle: extra['title'] as String?,
          );
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: Center(child: Text('Page non trouvée: ${state.matchedLocation}',
        style: const TextStyle(color: Colors.white))),
    ),
  );
});