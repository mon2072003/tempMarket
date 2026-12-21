import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/config/brand_config.dart';
import '../../core/services/supabase_service.dart';
import '../../core/services/media_service.dart';
import '../../data/models/user_model.dart';
import '../../data/models/product_model.dart';
import '../../data/models/order_model.dart';
import '../../data/models/notification_model.dart';
import '../../data/models/category_model.dart';
import '../../data/models/promo_code_model.dart';
import '../../viewmodels/products_viewmodel.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';

class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key});

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _userSearchQuery = '';
  String _productSearchQuery = '';

  // Controllers for Brand / Service Type Settings
  late TextEditingController _brandNameArCtrl;
  late TextEditingController _brandNameEnCtrl;
  late TextEditingController _hotlineCtrl;
  late TextEditingController _whatsappCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _deliveryFeeCtrl;
  late TextEditingController _vatPercentageCtrl;
  late TextEditingController _bannerImageUrlCtrl;
  List<String> _bannerImageUrls = [];
  late BusinessType _selectedBusinessType;

  // Controllers for Push Notification Broadcast
  final _notifTitleArCtrl = TextEditingController();
  final _notifTitleEnCtrl = TextEditingController();
  final _notifBodyArCtrl = TextEditingController();
  final _notifBodyEnCtrl = TextEditingController();
  bool _isSendingNotif = false;
  bool _isSavingBrandSettings = false;
  final _brandSettingsFormKey = GlobalKey<FormState>();

  // Real-time Supabase Data
  List<Map<String, dynamic>> _supabaseProfiles = [];
  List<Map<String, dynamic>> _supabaseOrders = [];
  List<Map<String, dynamic>> _supportTickets = [];
  List<Map<String, dynamic>> _driverApplications = [];
  List<Map<String, dynamic>> _supabaseReviews = [];
  String? _reviewAnalyticsError;
  bool _isLoadingSupabaseData = false;
  List<PromoCodeModel> _promoCodes = [];
  bool _isLoadingPromoCodes = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);
    _tabController.addListener(_onTabChanged);

    final currentBrand = Provider.of<ThemeViewModel>(
      context,
      listen: false,
    ).currentBrand;
    _brandNameArCtrl = TextEditingController(text: currentBrand.brandNameAr);
    _brandNameEnCtrl = TextEditingController(text: currentBrand.brandNameEn);
    _hotlineCtrl = TextEditingController(text: currentBrand.hotline);
    _whatsappCtrl = TextEditingController(text: currentBrand.whatsappNumber);
    _emailCtrl = TextEditingController(text: currentBrand.email);
    _addressCtrl = TextEditingController(text: currentBrand.addressAr);
    _deliveryFeeCtrl = TextEditingController(
      text: currentBrand.deliveryFee.toString(),
    );
    _vatPercentageCtrl = TextEditingController(
      text: currentBrand.vatPercentage.toString(),
    );
    _bannerImageUrls = List<String>.from(currentBrand.effectiveBannerImages);
    _bannerImageUrlCtrl = TextEditingController();
    _selectedBusinessType = currentBrand.businessType;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (Provider.of<AuthViewModel>(
            context,
            listen: false,
          ).currentUser?.role.name !=
          'admin')
        return;
      _loadSupabaseAdminData();
      _loadPromoCodes();
    });
  }

  Future<void> _loadSupabaseAdminData() async {
    final supabase = SupabaseService();
    if (!supabase.isInitialized) return;

    setState(() => _isLoadingSupabaseData = true);
    try {
      final profiles = await supabase.getProfiles();
      final orders = await supabase.getOrdersWithItems();
      final applications = await supabase.getDriverApplications();
      final supportTickets = await supabase.getSupportTickets();
      if (mounted) {
        setState(() {
          _supabaseProfiles = profiles;
          _supabaseOrders = orders;
          _driverApplications = applications;
          _supportTickets = supportTickets;
        });
      }
    } catch (_) {}
    try {
      final reviews = await supabase.getAllReviews();
      if (mounted) {
        setState(() {
          _supabaseReviews = reviews;
          _reviewAnalyticsError = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _reviewAnalyticsError = error.toString());
    }
    if (mounted) {
      setState(() => _isLoadingSupabaseData = false);
    }
  }

  Future<void> _loadPromoCodes() async {
    if (!SupabaseService().isInitialized) return;
    if (mounted) setState(() => _isLoadingPromoCodes = true);
    try {
      final promos = await SupabaseService().getPromoCodes();
      if (mounted) setState(() => _promoCodes = promos);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load promo codes.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingPromoCodes = false);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _brandNameArCtrl.dispose();
    _brandNameEnCtrl.dispose();
    _hotlineCtrl.dispose();
    _whatsappCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _deliveryFeeCtrl.dispose();
    _vatPercentageCtrl.dispose();
    _bannerImageUrlCtrl.dispose();
    _notifTitleArCtrl.dispose();
    _notifTitleEnCtrl.dispose();
    _notifBodyArCtrl.dispose();
    _notifBodyEnCtrl.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthViewModel>(context);
    final loc = AppLocalizations.of(context);
    if (!authVM.isReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (authVM.currentUser?.role.name != 'admin') {
      return Scaffold(
        appBar: AppBar(
          title: Text(loc.isArabic ? 'للمديرين فقط' : 'Admin access only'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              loc.isArabic
                  ? 'سجل الدخول بحساب مدير لفتح لوحة الإدارة.'
                  : 'Sign in with an admin account to open the manager dashboard.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final isWideDashboard = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          loc.isArabic ? 'لوحة تحكم وإدارة المنصة' : 'Platform Admin Dashboard',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: loc.isArabic
                ? 'تحديث بيانات tempMarket'
                : 'Refresh tempMarket data',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final refreshSuccessText = loc.isArabic
                  ? 'تم تحديث بيانات tempMarket'
                  : 'tempMarket data refreshed';
              final productsVM = Provider.of<ProductsViewModel>(
                context,
                listen: false,
              );

              await _loadSupabaseAdminData();
              if (!mounted) return;
              productsVM.loadProductsFromSupabase();
              messenger.showSnackBar(
                SnackBar(content: Text(refreshSuccessText)),
              );
            },
          ),
        ],
        bottom: isWideDashboard
            ? null
            : TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: primary,
                labelColor: primary,
                unselectedLabelColor: theme.colorScheme.onSurface.withAlpha(
                  140,
                ),
                tabs: [
                  Tab(
                    icon: const Icon(Icons.analytics_outlined, size: 20),
                    text: loc.isArabic
                        ? 'التقارير والمبيعات'
                        : 'Reports & Sales',
                  ),
                  Tab(
                    icon: const Icon(Icons.inventory_2_outlined, size: 20),
                    text: loc.isArabic
                        ? 'إدارة المنتجات'
                        : 'Products Management',
                  ),
                  Tab(
                    icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                    text: loc.isArabic
                        ? 'المنتجات المشتراة'
                        : 'Purchased Products',
                  ),
                  Tab(
                    icon: const Icon(Icons.manage_accounts_outlined, size: 20),
                    text: loc.isArabic
                        ? 'بيانات المستخدمين'
                        : 'Users Management',
                  ),
                  Tab(
                    icon: const Icon(Icons.support_agent_outlined, size: 20),
                    text: loc.isArabic
                        ? '\u0631\u0633\u0627\u0626\u0644 \u0627\u0644\u062F\u0639\u0645'
                        : 'Support Inbox',
                  ),
                  Tab(
                    icon: const Icon(Icons.delivery_dining_outlined, size: 20),
                    text: loc.isArabic
                        ? 'مراجعة طلبات المندوبين'
                        : 'Courier Review',
                  ),
                  Tab(
                    icon: const Icon(Icons.local_offer_outlined, size: 20),
                    text: loc.isArabic ? 'رموز الخصم' : 'Promo Codes',
                  ),
                  Tab(
                    icon: const Icon(Icons.tune_rounded, size: 20),
                    text: loc.isArabic
                        ? 'هوية الخدمة والتواصل'
                        : 'Brand & Contacts',
                  ),
                ],
              ),
      ),
      body: Column(
        children: [
          if (_isLoadingSupabaseData)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: Row(
              children: [
                if (isWideDashboard)
                  NavigationRail(
                    selectedIndex: _tabController.index,
                    onDestinationSelected: (index) =>
                        _tabController.animateTo(index),
                    labelType: NavigationRailLabelType.selected,
                    groupAlignment: -0.9,
                    leading: const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Icon(Icons.admin_panel_settings_outlined),
                    ),
                    destinations: [
                      NavigationRailDestination(
                        icon: const Icon(Icons.analytics_outlined),
                        label: Text(loc.isArabic ? 'التقارير' : 'Reports'),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.inventory_2_outlined),
                        label: Text(loc.isArabic ? 'المنتجات' : 'Products'),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.shopping_bag_outlined),
                        label: Text(loc.isArabic ? 'الطلبات' : 'Orders'),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.manage_accounts_outlined),
                        label: Text(loc.isArabic ? 'المستخدمون' : 'Users'),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.support_agent_outlined),
                        label: Text(loc.isArabic ? 'الدعم' : 'Support'),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.delivery_dining_outlined),
                        label: Text(loc.isArabic ? 'المندوبون' : 'Couriers'),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.local_offer_outlined),
                        label: Text(loc.isArabic ? 'العروض' : 'Promos'),
                      ),
                      NavigationRailDestination(
                        icon: const Icon(Icons.tune_rounded),
                        label: Text(loc.isArabic ? 'الإعدادات' : 'Settings'),
                      ),
                    ],
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final contentWidth = constraints.maxWidth > 1400
                          ? 1400.0
                          : constraints.maxWidth;
                      return Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: contentWidth,
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildReportsTab(theme, loc, primary),
                              _buildProductsTab(theme, loc, primary),
                              _buildPurchasedOrdersTab(theme, loc, primary),
                              _buildUsersTab(theme, loc, primary),
                              _buildSupportInboxTab(theme, loc, primary),
                              _buildCourierApplicationsTab(theme, loc, primary),
                              _buildPromoCodesTab(theme, loc, primary),
                              _buildBrandSettingsTab(theme, loc, primary),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 1: REPORTS & ANALYTICS (SUPABASE DATA)
  // ==========================================
  Widget _buildReportsTab(
    ThemeData theme,
    AppLocalizations loc,
    Color primary,
  ) {
    final productsVM = Provider.of<ProductsViewModel>(context);

    final totalOrdersCount = _supabaseOrders.length;
    final revenueOrders = _supabaseOrders
        .where(
          (order) => order['status']?.toString().toLowerCase() != 'cancelled',
        )
        .toList();
    final totalRevenue = revenueOrders.fold<double>(
      0,
      (sum, order) => sum + ((order['total'] as num?)?.toDouble() ?? 0),
    );
    final completedOrdersCount = _supabaseOrders
        .where(
          (order) => order['status']?.toString().toLowerCase() == 'delivered',
        )
        .length;
    final avgOrderVal = revenueOrders.isNotEmpty
        ? totalRevenue / revenueOrders.length
        : 0.0;
    final now = DateTime.now();
    final monthlyStats = List.generate(6, (index) {
      final month = DateTime(now.year, now.month - (5 - index));
      final monthOrders = revenueOrders.where((order) {
        final createdAt = DateTime.tryParse(
          order['created_at']?.toString() ?? '',
        )?.toLocal();
        return createdAt != null &&
            createdAt.year == month.year &&
            createdAt.month == month.month;
      }).toList();
      final revenue = monthOrders.fold<double>(
        0,
        (sum, order) => sum + ((order['total'] as num?)?.toDouble() ?? 0),
      );
      return (month: month, orderCount: monthOrders.length, revenue: revenue);
    });
    final maxMonthlyRevenue = monthlyStats.fold<double>(
      0,
      (maxValue, stat) => stat.revenue > maxValue ? stat.revenue : maxValue,
    );
    final monthNamesEn = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final monthNamesAr = [
      '\u064A\u0646\u0627\u064A\u0631',
      '\u0641\u0628\u0631\u0627\u064A\u0631',
      '\u0645\u0627\u0631\u0633',
      '\u0623\u0628\u0631\u064A\u0644',
      '\u0645\u0627\u064A\u0648',
      '\u064A\u0648\u0646\u064A\u0648',
      '\u064A\u0648\u0644\u064A\u0648',
      '\u0623\u063A\u0633\u0637\u0633',
      '\u0633\u0628\u062A\u0645\u0628\u0631',
      '\u0623\u0643\u062A\u0648\u0628\u0631',
      '\u0646\u0648\u0641\u0645\u0628\u0631',
      '\u062F\u064A\u0633\u0645\u0628\u0631',
    ];
    final userCount = _supabaseProfiles.length;
    final reviewRatings = _supabaseReviews
        .map((row) => (row['rating'] as num?)?.toDouble())
        .whereType<double>()
        .where((rating) => rating >= 1 && rating <= 5)
        .toList();
    final averageReviewRating = reviewRatings.isEmpty
        ? 0.0
        : reviewRatings.reduce((a, b) => a + b) / reviewRatings.length;
    final ratingDistribution = <int, int>{
      for (var stars = 5; stars >= 1; stars--)
        stars: reviewRatings.where((rating) => rating.round() == stars).length,
    };
    final productReviewGroups = <String, List<double>>{};
    for (final row in _supabaseReviews) {
      final rating = (row['rating'] as num?)?.toDouble();
      final productId = row['product_id']?.toString();
      if (rating != null && productId != null && rating >= 1 && rating <= 5) {
        productReviewGroups.putIfAbsent(productId, () => []).add(rating);
      }
    }
    final topReviewedProducts = productReviewGroups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Connection Status
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withAlpha(15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF10B981).withAlpha(80)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_done_rounded,
                  color: Color(0xFF10B981),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    loc.isArabic
                        ? 'تقارير tempMarket محدثة مباشرة ببيانات المعاملات'
                        : 'Reports show live sales and customer metrics',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // KPI Cards Grid (adaptive width, natural height to avoid clipping)
          LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final columns = availableWidth >= 1020
                  ? 4
                  : availableWidth >= 540
                  ? 2
                  : 1;
              const spacing = 12.0;
              final cardWidth = columns == 1
                  ? availableWidth
                  : (availableWidth - spacing * (columns - 1)) / columns;
              final kpiCards = [
                _buildKpiCard(
                  title: loc.isArabic ? 'إجمالي المبيعات' : 'Total Revenue',
                  value:
                      '${totalRevenue.toStringAsFixed(1)} ${loc.translate("sar")}',
                  growth: '+28.4%',
                  icon: Icons.payments_outlined,
                  color: const Color(0xFF10B981),
                  theme: theme,
                ),
                _buildKpiCard(
                  title: loc.isArabic ? 'إجمالي الطلبات' : 'Total Orders',
                  value: '$totalOrdersCount ${loc.isArabic ? "طلب" : "orders"}',
                  growth: '+14.2%',
                  icon: Icons.shopping_cart_checkout_outlined,
                  color: const Color(0xFF3B82F6),
                  theme: theme,
                ),
                _buildKpiCard(
                  title: loc.isArabic
                      ? 'طلبات اكتملت بنجاح'
                      : 'Delivered Orders',
                  value:
                      '$completedOrdersCount ${loc.isArabic ? "مكتمل" : "completed"}',
                  growth: '+19.0%',
                  icon: Icons.task_alt_rounded,
                  color: const Color(0xFF8B5CF6),
                  theme: theme,
                ),
                _buildKpiCard(
                  title: loc.isArabic
                      ? 'المستخدمين المسجلين'
                      : 'Registered Users',
                  value: '$userCount ${loc.isArabic ? "مستخدم" : "users"}',
                  growth: '+35.5%',
                  icon: Icons.people_outline_rounded,
                  color: const Color(0xFFF59E0B),
                  theme: theme,
                ),
              ];
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final card in kpiCards)
                    SizedBox(width: cardWidth, child: card),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Average Basket & Products Metric
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 460;
                  final badge = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${productsVM.products.length} ${loc.isArabic ? "منتج مسجل" : "products"}',
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  );
                  return Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      SizedBox(
                        width: compact
                            ? constraints.maxWidth
                            : constraints.maxWidth - 150,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: primary.withAlpha(25),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.point_of_sale_rounded,
                                color: primary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    loc.isArabic
                                        ? 'متوسط قيمة سلة الشراء (AOV)'
                                        : 'Average Order Value (AOV)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurface
                                          .withAlpha(140),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${avgOrderVal.toStringAsFixed(1)} ${loc.translate("sar")}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      badge,
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Monthly Statistics & Review Analytics (side-by-side on wide screens)
          _responsiveFieldPair(
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.bar_chart_rounded, color: primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            loc.isArabic
                                ? '\u0625\u062D\u0635\u0627\u0626\u064A\u0627\u062A \u0634\u0647\u0631\u064A\u0629'
                                : 'Monthly statistics',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          loc.isArabic
                              ? '\u0622\u062E\u0631 6 \u0623\u0634\u0647\u0631'
                              : 'Last 6 months',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${monthlyStats.last.revenue.toStringAsFixed(0)} ${loc.translate('sar')}',
                            style: TextStyle(
                              color: primary,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${monthlyStats.last.orderCount} ${loc.isArabic ? '\u0637\u0644\u0628' : 'orders'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 142,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final stat in monthlyStats)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        stat.revenue.toStringAsFixed(0),
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      width: double.infinity,
                                      height: maxMonthlyRevenue == 0
                                          ? 4
                                          : 76 *
                                                stat.revenue /
                                                maxMonthlyRevenue,
                                      decoration: BoxDecoration(
                                        color:
                                            stat.month.month == now.month &&
                                                stat.month.year == now.year
                                            ? primary
                                            : primary.withAlpha(110),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      loc.isArabic
                                          ? monthNamesAr[stat.month.month - 1]
                                          : monthNamesEn[stat.month.month - 1],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 9,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    Text(
                                      '${stat.orderCount} ${loc.isArabic ? '\u0637\u0644\u0628' : 'orders'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 8,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.reviews_outlined, color: primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            loc.isArabic
                                ? 'تحليلات تقييمات العملاء'
                                : 'Customer review analytics',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (_isLoadingSupabaseData)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_reviewAnalyticsError != null)
                      Text(
                        loc.isArabic
                            ? 'تعذر تحميل التقييمات من قاعدة البيانات: $_reviewAnalyticsError'
                            : 'Could not load review rows from the database: $_reviewAnalyticsError',
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      )
                    else ...[
                      _responsiveFieldPair(
                        _reviewMetric(
                          loc.isArabic ? 'إجمالي التقييمات' : 'Total reviews',
                          '${_supabaseReviews.length}',
                          Icons.rate_review_outlined,
                          theme,
                        ),
                        _reviewMetric(
                          loc.isArabic ? 'متوسط النجوم' : 'Average rating',
                          reviewRatings.isEmpty
                              ? '—'
                              : '${averageReviewRating.toStringAsFixed(2)} / 5',
                          Icons.star_rounded,
                          theme,
                        ),
                        breakpoint: 320,
                        spacing: 10,
                      ),
                      const SizedBox(height: 14),
                      for (final stars in [5, 4, 3, 2, 1])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 42,
                                child: Text(
                                  '$stars',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: reviewRatings.isEmpty
                                      ? 0
                                      : ratingDistribution[stars]! /
                                            reviewRatings.length,
                                  minHeight: 7,
                                  borderRadius: BorderRadius.circular(8),
                                  color: primary,
                                  backgroundColor:
                                      theme.colorScheme.surfaceContainerHighest,
                                ),
                              ),
                              SizedBox(
                                width: 36,
                                child: Text(
                                  '${ratingDistribution[stars]}',
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (topReviewedProducts.isNotEmpty) ...[
                        const Divider(height: 22),
                        Text(
                          loc.isArabic
                              ? 'الأكثر حصولًا على تقييمات'
                              : 'Most reviewed products',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        for (final entry in topReviewedProducts.take(5))
                          Builder(
                            builder: (context) {
                              final matchingProducts = productsVM.products
                                  .where((p) => p.id == entry.key);
                              final product = matchingProducts.isEmpty
                                  ? null
                                  : matchingProducts.first;
                              final mean =
                                  entry.value.reduce((a, b) => a + b) /
                                  entry.value.length;
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  product?.localizedName(loc.isArabic) ??
                                      entry.key,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Text(
                                  '${mean.toStringAsFixed(1)} . ${entry.value.length}',
                                ),
                              );
                            },
                          ),
                      ],
                      if (_supabaseReviews.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            loc.isArabic
                                ? 'لا توجد تقييمات محفوظة حتى الآن.'
                                : 'No reviews have been saved yet.',
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            breakpoint: 920,
            spacing: 16,
          ),
          const SizedBox(height: 20),

          // Top Selling Categories & Products Overview
          Text(
            loc.isArabic
                ? 'نظرة سريعة على الكتالوج والمنتجات'
                : 'Products Overview',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),

          _responsiveCardGrid(
            itemCount: productsVM.products.take(5).length,
            minCardWidth: 340,
            maxColumns: 2,
            spacing: 10,
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemBuilder: (context, i) {
              final prod = productsVM.products[i];
              return Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerHighest.withAlpha(80),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      prod.images.isNotEmpty ? prod.images.first : '',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 48,
                        height: 48,
                        color: primary.withAlpha(30),
                        child: Icon(Icons.inventory_2_outlined, color: primary),
                      ),
                    ),
                  ),
                  title: Text(
                    prod.localizedName(loc.isArabic),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    '${prod.price} ${loc.translate("sar")} | ${loc.isArabic ? "المخزون:" : "Stock:"} ${prod.stockCount}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: prod.inStock
                          ? Colors.green.withAlpha(25)
                          : Colors.red.withAlpha(25),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      prod.inStock
                          ? (loc.isArabic ? 'متوفر' : 'In Stock')
                          : (loc.isArabic ? 'نفذ' : 'Out'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: prod.inStock ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 2: PRODUCTS MANAGEMENT (EDIT, DELETE, ADD)
  // ==========================================
  Widget _productInfoBadge(IconData icon, String label, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withAlpha(150),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsTab(
    ThemeData theme,
    AppLocalizations loc,
    Color primary,
  ) {
    final productsVM = Provider.of<ProductsViewModel>(context);
    final filteredProds = productsVM.products.where((p) {
      if (_productSearchQuery.isEmpty) return true;
      final query = _productSearchQuery.toLowerCase();
      return p.nameAr.toLowerCase().contains(query) ||
          p.nameEn.toLowerCase().contains(query) ||
          p.price.toString().contains(query);
    }).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primary,
        onPressed: () => _showAddProductModal(context),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          loc.isArabic ? 'إضافة منتج جديد' : 'Add Product',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search & Quick Action Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final searchWidth = (constraints.maxWidth - 116)
                    .clamp(120.0, constraints.maxWidth)
                    .toDouble();
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: searchWidth,
                      child: TextField(
                        onChanged: (val) =>
                            setState(() => _productSearchQuery = val),
                        decoration: InputDecoration(
                          hintText: loc.isArabic
                              ? 'بحث في المنتجات بالاسم أو السعر...'
                              : 'Search products...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: theme.colorScheme.surfaceContainerHighest
                              .withAlpha(100),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 0,
                            horizontal: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: loc.isArabic
                          ? 'إدارة التصنيفات'
                          : 'Manage categories',
                      style: IconButton.styleFrom(
                        backgroundColor: primary.withAlpha(20),
                      ),
                      icon: Icon(Icons.category_outlined, color: primary),
                      onPressed: () => _showCategoryManager(context),
                    ),
                    IconButton(
                      tooltip: loc.isArabic
                          ? 'تحديث المنتجات'
                          : 'Refresh Products',
                      style: IconButton.styleFrom(
                        backgroundColor: primary.withAlpha(20),
                      ),
                      icon: Icon(Icons.cloud_sync_rounded, color: primary),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final isAr = loc.isArabic;
                        final success = await productsVM
                            .refreshProductsFromSupabase();
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              success
                                  ? (isAr
                                        ? 'تم تحديث منتجات tempMarket'
                                        : 'tempMarket products refreshed!')
                                  : 'Failed: ${productsVM.errorMessage}',
                            ),
                            backgroundColor: success
                                ? const Color(0xFF10B981)
                                : Colors.red,
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),

          // Products List
          Expanded(
            child: productsVM.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredProds.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 64,
                          color: theme.colorScheme.onSurface.withAlpha(100),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          loc.isArabic
                              ? 'لا توجد منتجات مطابقة'
                              : 'No products found',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  )
                : _responsiveCardGrid(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    minCardWidth: 340,
                    maxColumns: 3,
                    spacing: 12,
                    itemCount: filteredProds.length,
                    itemBuilder: (context, index) {
                      final prod = filteredProds[index];
                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Product Image
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  prod.images.isNotEmpty
                                      ? prod.images.first
                                      : '',
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 64,
                                    height: 64,
                                    color: primary.withAlpha(25),
                                    child: Icon(
                                      Icons.inventory_2_outlined,
                                      color: primary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Product Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      prod.localizedName(loc.isArabic),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${prod.price} ${loc.translate("sar")} | ${loc.isArabic ? "المخزون:" : "Stock:"} ${prod.stockCount} ${prod.localizedUnit(loc.isArabic)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.colorScheme.onSurface
                                            .withAlpha(160),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: primary.withAlpha(20),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        prod.businessType,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 5,
                                      runSpacing: 4,
                                      children: [
                                        _productInfoBadge(
                                          Icons.photo_library_outlined,
                                          '${prod.images.length} ${loc.isArabic ? "صور" : "photos"}',
                                          theme,
                                        ),
                                        _productInfoBadge(
                                          Icons.star_rounded,
                                          '${prod.rating.toStringAsFixed(1)} (${prod.reviewCount})',
                                          theme,
                                        ),
                                        if (prod.hasDiscount)
                                          _productInfoBadge(
                                            Icons.local_offer_outlined,
                                            '-${prod.discountPercentage}%',
                                            theme,
                                          ),
                                        if (prod.isFeatured)
                                          _productInfoBadge(
                                            Icons.rocket_launch_outlined,
                                            loc.isArabic ? 'مميز' : 'Featured',
                                            theme,
                                          ),
                                        _productInfoBadge(
                                          prod.inStock
                                              ? Icons.check_circle_outline
                                              : Icons.remove_circle_outline,
                                          prod.inStock
                                              ? (loc.isArabic
                                                    ? 'متاح'
                                                    : 'In stock')
                                              : (loc.isArabic
                                                    ? 'نفد'
                                                    : 'Out of stock'),
                                          theme,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              // Edit & Delete Actions
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      color: Color(0xFF3B82F6),
                                      size: 20,
                                    ),
                                    tooltip: loc.isArabic
                                        ? 'تعديل المنتج'
                                        : 'Edit Product',
                                    onPressed: () =>
                                        _showEditProductDialog(context, prod),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: Color(0xFFEF4444),
                                      size: 20,
                                    ),
                                    tooltip: loc.isArabic
                                        ? 'حذف المنتج'
                                        : 'Delete Product',
                                    onPressed: () =>
                                        _showDeleteConfirmDialog(context, prod),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCategoryManager(BuildContext context) async {
    final loc = AppLocalizations.of(context);
    final productsVM = Provider.of<ProductsViewModel>(context, listen: false);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final categories = productsVM.categories;
            return AlertDialog(
              title: Text(
                loc.isArabic ? 'إدارة التصنيفات' : 'Manage categories',
              ),
              content: SizedBox(
                width: (MediaQuery.sizeOf(context).width * 0.9)
                    .clamp(280.0, 420.0)
                    .toDouble(),
                child: categories.isEmpty
                    ? Text(
                        loc.isArabic
                            ? 'لا توجد تصنيفات بعد'
                            : 'No categories yet',
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: categories.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          final productCount = productsVM.allProducts
                              .where(
                                (product) => product.categoryId == category.id,
                              )
                              .length;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.category_outlined),
                            title: Text(category.localizedName(loc.isArabic)),
                            subtitle: Text(
                              '${category.nameAr} • $productCount ${loc.isArabic ? 'منتج' : 'products'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Wrap(
                              spacing: 0,
                              children: [
                                IconButton(
                                  tooltip: loc.isArabic ? 'تعديل' : 'Edit',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () async {
                                    final saved = await _showCategoryEditor(
                                      context,
                                      category,
                                    );
                                    if (saved && mounted) setDialogState(() {});
                                  },
                                ),
                                IconButton(
                                  tooltip: loc.isArabic ? 'حذف' : 'Delete',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: productCount > 0
                                      ? () => ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  loc.isArabic
                                                      ? 'انقل المنتجات إلى تصنيف آخر قبل حذف هذا التصنيف.'
                                                      : 'Move this category’s products to another category before deleting it.',
                                                ),
                                              ),
                                            )
                                      : () async {
                                          final deleted = await productsVM
                                              .deleteAdminCategory(category.id);
                                          if (!context.mounted) return;
                                          if (deleted) {
                                            setDialogState(() {});
                                          } else {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  loc.isArabic
                                                      ? 'تعذر حذف التصنيف.'
                                                      : 'Could not delete the category.',
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              actions: [
                TextButton.icon(
                  onPressed: () async {
                    final saved = await _showCategoryEditor(context);
                    if (saved && mounted) setDialogState(() {});
                  },
                  icon: const Icon(Icons.add),
                  label: Text(loc.isArabic ? 'إضافة تصنيف' : 'Add category'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(loc.translate('cancel')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<bool> _showCategoryEditor(
    BuildContext context, [
    CategoryModel? category,
  ]) async {
    final loc = AppLocalizations.of(context);
    final nameArController = TextEditingController(
      text: category?.nameAr ?? '',
    );
    final nameEnController = TextEditingController(
      text: category?.nameEn ?? '',
    );
    var businessType = category?.businessType ?? 'all';
    var isSaving = false;
    var errorText = '';
    final productsVM = Provider.of<ProductsViewModel>(context, listen: false);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            category == null
                ? (loc.isArabic ? 'إضافة تصنيف' : 'Add category')
                : (loc.isArabic ? 'تعديل التصنيف' : 'Edit category'),
          ),
          content: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameArController,
                    textDirection: TextDirection.rtl,
                    decoration: InputDecoration(
                      labelText: loc.isArabic
                          ? 'اسم التصنيف بالعربية'
                          : 'Category name in Arabic',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameEnController,
                    decoration: InputDecoration(
                      labelText: loc.isArabic
                          ? 'اسم التصنيف بالإنجليزية'
                          : 'Category name in English',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: businessType,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: loc.isArabic ? 'نوع النشاط' : 'Business type',
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text(loc.isArabic ? 'الكل' : 'All'),
                      ),
                      DropdownMenuItem(
                        value: 'factory',
                        child: Text(loc.isArabic ? 'مصنع' : 'Factory'),
                      ),
                      DropdownMenuItem(
                        value: 'mall',
                        child: Text(loc.isArabic ? 'متجر' : 'Mall'),
                      ),
                      DropdownMenuItem(
                        value: 'pharmacy',
                        child: Text(loc.isArabic ? 'صيدلية' : 'Pharmacy'),
                      ),
                      DropdownMenuItem(
                        value: 'restaurant',
                        child: Text(loc.isArabic ? 'مطعم' : 'Restaurant'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null)
                        setDialogState(() => businessType = value);
                    },
                  ),
                  if (errorText.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(errorText, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving
                  ? null
                  : () => Navigator.pop(dialogContext, false),
              child: Text(loc.translate('cancel')),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final nameAr = nameArController.text.trim();
                      final nameEn = nameEnController.text.trim();
                      if (nameAr.isEmpty || nameEn.isEmpty) {
                        setDialogState(
                          () => errorText = loc.isArabic
                              ? 'أدخل اسم التصنيف باللغتين.'
                              : 'Enter the category name in both languages.',
                        );
                        return;
                      }
                      setDialogState(() {
                        isSaving = true;
                        errorText = '';
                      });
                      final value = CategoryModel(
                        id:
                            category?.id ??
                            'cat_${DateTime.now().microsecondsSinceEpoch}',
                        nameAr: nameAr,
                        nameEn: nameEn,
                        businessType: businessType,
                        productCount: category?.productCount ?? 0,
                        icon: Icons.category_outlined,
                      );
                      final success = category == null
                          ? await productsVM.addAdminCategory(value)
                          : await productsVM.updateAdminCategory(value);
                      if (!dialogContext.mounted) return;
                      if (success) {
                        Navigator.pop(dialogContext, true);
                      } else {
                        setDialogState(() {
                          isSaving = false;
                          errorText =
                              productsVM.errorMessage ??
                              (loc.isArabic
                                  ? 'تعذر حفظ التصنيف. تحقق من الاتصال وحاول مرة أخرى.'
                                  : 'Could not save the category. Check your connection and try again.');
                        });
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(loc.isArabic ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
    nameArController.dispose();
    nameEnController.dispose();
    return saved ?? false;
  }

  // ==========================================
  // TAB 3: PURCHASED PRODUCTS & ORDERS LOG
  // ==========================================
  Widget _buildPurchasedOrdersTab(
    ThemeData theme,
    AppLocalizations loc,
    Color primary,
  ) {
    final productsVM = Provider.of<ProductsViewModel>(context);
    final allOrders = _supabaseOrders
        .map(
          (row) => OrderModel.fromSupabase(
            row,
            productsPool: productsVM.allProducts,
          ),
        )
        .toList();
    final customerNames = <String, String>{
      for (final profile in _supabaseProfiles)
        if (profile['id'] != null && profile['name'] != null)
          profile['id'].toString(): profile['name'].toString(),
    };

    // Filter into In-Progress vs Successfully Delivered
    final inProgressOrders = allOrders
        .where((o) => o.status != OrderStatus.delivered)
        .toList();
    final deliveredOrders = allOrders
        .where((o) => o.status == OrderStatus.delivered)
        .toList();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: theme.colorScheme.surface,
            child: TabBar(
              indicatorColor: primary,
              labelColor: primary,
              tabs: [
                Tab(
                  icon: const Icon(Icons.pending_actions_rounded, size: 18),
                  text:
                      '${loc.isArabic ? "قيد الشراء والتجهيز" : "In Progress"} (${inProgressOrders.length})',
                ),
                Tab(
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  text:
                      '${loc.isArabic ? "تم شراؤها بنجاح" : "Completed Purchases"} (${deliveredOrders.length})',
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildPurchasedOrdersList(
                  inProgressOrders,
                  theme,
                  loc,
                  primary,
                  isInProgress: true,
                  customerNames: customerNames,
                ),
                _buildPurchasedOrdersList(
                  deliveredOrders,
                  theme,
                  loc,
                  primary,
                  isInProgress: false,
                  customerNames: customerNames,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchasedOrdersList(
    List<OrderModel> orders,
    ThemeData theme,
    AppLocalizations loc,
    Color primary, {
    required bool isInProgress,
    required Map<String, String> customerNames,
  }) {
    if (orders.isEmpty && _isLoadingSupabaseData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isInProgress
                  ? Icons.hourglass_empty_rounded
                  : Icons.inventory_rounded,
              size: 56,
              color: theme.colorScheme.onSurface.withAlpha(100),
            ),
            const SizedBox(height: 12),
            Text(
              isInProgress
                  ? (loc.isArabic
                        ? 'لا توجد طلبات جارية حالياً'
                        : 'No in-progress orders')
                  : (loc.isArabic
                        ? 'لا توجد منتجات مشتراة مكتملة بعد'
                        : 'No completed purchases yet'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    return _responsiveCardGrid(
      padding: const EdgeInsets.all(16),
      minCardWidth: 360,
      maxColumns: 2,
      spacing: 14,
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        final customerName =
            customerNames[order.customerId] ??
            (order.customerId.isEmpty
                ? (loc.isArabic ? '\u0639\u0645\u064a\u0644' : 'Customer')
                : 'User ');
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Order Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${loc.translate("order_id")}: ${order.id}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isInProgress
                            ? Colors.amber.withAlpha(30)
                            : Colors.green.withAlpha(30),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        order.status.localized(loc.isArabic),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isInProgress
                              ? Colors.amber.shade900
                              : Colors.green.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (order.customerId.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            customerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 20),

                // Purchased Items List
                Text(
                  loc.isArabic
                      ? 'المنتجات المشتراة في هذا الطلب:'
                      : 'Purchased Items:',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...order.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(
                            item.product.images.isNotEmpty
                                ? item.product.images.first
                                : '',
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 36,
                              height: 36,
                              color: primary.withAlpha(20),
                              child: Icon(
                                Icons.inventory_2_outlined,
                                size: 18,
                                color: primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.product.localizedName(loc.isArabic),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            '${item.quantity} x ${item.product.price} = ${item.totalPrice.toStringAsFixed(1)} ${loc.translate("sar")}',
                            textAlign: TextAlign.end,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 20),

                // Order Footer (Address & Total)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              order.deliveryAddress,
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.colorScheme.onSurface.withAlpha(
                                  160,
                                ),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Text(
                        '${loc.translate("total")}: ${order.total.toStringAsFixed(1)} ${loc.translate("sar")}',
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // TAB 4: USERS MANAGEMENT (SUPABASE PROFILES)
  // ==========================================
  Widget _buildUsersTab(ThemeData theme, AppLocalizations loc, Color primary) {
    final displayUsers = _supabaseProfiles.map((p) {
      final roleName = p['role']?.toString().toLowerCase();
      final roles = UserRole.values.where((value) => value.name == roleName);
      return UserModel(
        id: p['id']?.toString() ?? '',
        name: p['name']?.toString() ?? 'مستخدم',
        email: p['id']?.toString() ?? '—',
        phone: p['phone']?.toString() ?? '0500000000',
        role: roles.isEmpty ? UserRole.customer : roles.first,
        address: p['address']?.toString() ?? 'الرياض',
        avatarUrl: p['avatar_url']?.toString().trim() ?? '',
      );
    }).toList();

    final filteredUsers = displayUsers.where((u) {
      if (_userSearchQuery.isEmpty) return true;
      return u.name.toLowerCase().contains(_userSearchQuery.toLowerCase()) ||
          u.phone.contains(_userSearchQuery) ||
          u.email.toLowerCase().contains(_userSearchQuery.toLowerCase());
    }).toList();

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (val) => setState(() => _userSearchQuery = val),
            decoration: InputDecoration(
              hintText: loc.isArabic
                  ? 'بحث في المستخدمين بالاسم أو الهاتف...'
                  : 'Search users...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest.withAlpha(
                100,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 0,
                horizontal: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        // Users Count Badge
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${loc.isArabic ? "إجمالي المستخدمين:" : "Total Users:"} ${filteredUsers.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              if (_supabaseProfiles.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withAlpha(20),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Live',
                    style: TextStyle(
                      color: Color(0xFF10B981),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Users List (adaptive grid)
        Expanded(
          child: _responsiveCardGrid(
            padding: const EdgeInsets.all(16),
            minCardWidth: 320,
            maxColumns: 3,
            spacing: 12,
            itemCount: filteredUsers.length,
            itemBuilder: (context, index) {
              final user = filteredUsers[index];
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: user.avatarUrl.isNotEmpty
                        ? NetworkImage(user.avatarUrl)
                        : null,
                    backgroundColor: primary.withAlpha(30),
                    child: user.avatarUrl.isEmpty
                        ? Icon(Icons.person, color: primary)
                        : null,
                  ),
                  title: Text(
                    user.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    '${user.phone} | ${user.address}',
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface.withAlpha(150),
                    ),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) =>
                        _managePlatformUser(user.id, action, loc),
                    itemBuilder: (context) {
                      final profile = _supabaseProfiles.firstWhere(
                        (row) => row['id']?.toString() == user.id,
                      );
                      final banned = profile['is_banned'] == true;
                      return [
                        PopupMenuItem(
                          value: 'role',
                          child: Text(
                            loc.isArabic
                                ? '\u062A\u063A\u064A\u064A\u0631 \u0627\u0644\u062F\u0648\u0631'
                                : 'Change role',
                          ),
                        ),
                        PopupMenuItem(
                          value: banned ? 'unban' : 'ban',
                          child: Text(
                            banned
                                ? (loc.isArabic
                                      ? '\u0625\u0644\u063A\u0627\u0621 \u0627\u0644\u062D\u0638\u0631'
                                      : 'Unban')
                                : (loc.isArabic ? '\u062D\u0638\u0631' : 'Ban'),
                          ),
                        ),
                      ];
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          loc.isArabic ? user.role.titleAr : user.role.titleEn,
                          style: TextStyle(
                            color: primary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Icon(Icons.more_vert),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _managePlatformUser(
    String userId,
    String action,
    AppLocalizations loc,
  ) async {
    final profile = _supabaseProfiles.firstWhere(
      (row) => row['id']?.toString() == userId,
    );
    String? role;
    if (action == 'role') {
      role = await showDialog<String>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text(
            loc.isArabic
                ? '\u0627\u062E\u062A\u0631 \u0635\u0644\u0627\u062D\u064A\u0629 \u0627\u0644\u0645\u0633\u062A\u062E\u062F\u0645'
                : 'Choose account role',
          ),
          children: UserRole.values
              .map(
                (item) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(dialogContext, item.name),
                  child: Text(loc.isArabic ? item.titleAr : item.titleEn),
                ),
              )
              .toList(),
        ),
      );
      if (role == null) return;
    }

    final saved = await SupabaseService().updateManagedUser(
      userId: userId,
      isBanned: action == 'ban'
          ? true
          : action == 'unban'
          ? false
          : profile['is_banned'] == true,
      role: role,
    );
    if (!mounted) return;
    if (saved) await _loadSupabaseAdminData();
    if (!mounted) return;

    final successMessage = action == 'role'
        ? (loc.isArabic
              ? '\u062A\u0645 \u062A\u062D\u062F\u064A\u062B \u0635\u0644\u0627\u062D\u064A\u0629 \u0627\u0644\u0645\u0633\u062A\u062E\u062F\u0645'
              : 'User role updated')
        : action == 'unban'
        ? (loc.isArabic
              ? '\u062A\u0645 \u0625\u0644\u063A\u0627\u0621 \u0627\u0644\u062D\u0638\u0631 \u0639\u0646 \u0627\u0644\u0645\u0633\u062A\u062E\u062F\u0645'
              : 'User unbanned')
        : (loc.isArabic
              ? '\u062A\u0645 \u062D\u0638\u0631 \u0627\u0644\u0645\u0633\u062A\u062E\u062F\u0645'
              : 'User banned');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? successMessage
              : (loc.isArabic
                    ? '\u062A\u0639\u0630\u0631 \u062A\u062D\u062F\u064A\u062B \u0627\u0644\u0645\u0633\u062A\u062E\u062F\u0645'
                    : 'Could not update user'),
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: saved ? Colors.green.shade700 : Colors.red,
      ),
    );
  }

  Widget _buildSupportInboxTab(
    ThemeData theme,
    AppLocalizations loc,
    Color primary,
  ) {
    if (_supportTickets.isEmpty) {
      return Center(
        child: Text(
          loc.isArabic
              ? '\u0644\u0627 \u062A\u0648\u062C\u062F \u0631\u0633\u0627\u0626\u0644 \u062F\u0639\u0645 \u062D\u0627\u0644\u064A\u0627\u064B'
              : 'No support requests yet',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSupabaseAdminData,
      child: _responsiveCardGrid(
        padding: const EdgeInsets.all(16),
        minCardWidth: 340,
        maxColumns: 2,
        spacing: 12,
        itemCount: _supportTickets.length,
        itemBuilder: (context, index) {
          final ticket = _supportTickets[index];
          final replied = (ticket['admin_reply']?.toString() ?? '').isNotEmpty;
          final subject = _supportSubjectLabel(
            ticket['subject']?.toString() ?? '',
            loc.isArabic,
          );
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              title: Text(
                ticket['user_name']?.toString() ??
                    (loc.isArabic ? '\u0639\u0645\u064A\u0644' : 'Customer'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ticket['user_email']?.toString() ?? ''),
                    const SizedBox(height: 4),
                    Text(
                      '$subject: ${ticket['message']?.toString() ?? ''}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      replied
                          ? (loc.isArabic
                                ? '\u062A\u0645 \u0627\u0644\u0631\u062F'
                                : 'Replied')
                          : (loc.isArabic
                                ? '\u0628\u0627\u0646\u062A\u0638\u0627\u0631 \u0627\u0644\u0631\u062F'
                                : 'Awaiting reply'),
                      style: TextStyle(
                        color: replied ? Colors.green : Colors.orange.shade800,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              trailing: Icon(Icons.reply_rounded, color: primary),
              onTap: () => _replyToSupportTicket(ticket, subject, loc),
            ),
          );
        },
      ),
    );
  }

  String _supportSubjectLabel(String subject, bool isArabic) {
    return switch (subject) {
      'order_inquiry' =>
        isArabic
            ? '\u0627\u0633\u062A\u0641\u0633\u0627\u0631 \u0639\u0646 \u0637\u0644\u0628'
            : 'Order inquiry',
      'product_inquiry' =>
        isArabic
            ? '\u0627\u0633\u062A\u0641\u0633\u0627\u0631 \u0639\u0646 \u0645\u0646\u062A\u062C'
            : 'Product inquiry',
      'delivery_inquiry' =>
        isArabic
            ? '\u0627\u0633\u062A\u0641\u0633\u0627\u0631 \u0639\u0646 \u0627\u0644\u062A\u0648\u0635\u064A\u0644'
            : 'Delivery inquiry',
      'feedback' =>
        isArabic
            ? '\u0634\u0643\u0648\u0649 \u0623\u0648 \u0627\u0642\u062A\u0631\u0627\u062D'
            : 'Feedback / complaint',
      _ => subject,
    };
  }

  Future<void> _replyToSupportTicket(
    Map<String, dynamic> ticket,
    String subject,
    AppLocalizations loc,
  ) async {
    final replyController = TextEditingController(
      text: ticket['admin_reply']?.toString() ?? '',
    );
    final shouldSend = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          loc.isArabic
              ? '\u0631\u062F \u0639\u0644\u0649 \u0637\u0644\u0628 \u0627\u0644\u062F\u0639\u0645'
              : 'Reply to support request',
        ),
        content: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ticket['user_name'] ?? ''} · $subject',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(ticket['message']?.toString() ?? ''),
                const SizedBox(height: 16),
                TextField(
                  controller: replyController,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(
                    labelText: loc.isArabic
                        ? '\u0631\u062F \u0641\u0631\u064A\u0642 \u0627\u0644\u062F\u0639\u0645'
                        : 'Your reply',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              loc.isArabic ? '\u0625\u0644\u063A\u0627\u0621' : 'Cancel',
            ),
          ),
          FilledButton.icon(
            onPressed: () {
              if (replyController.text.trim().isNotEmpty) {
                Navigator.pop(dialogContext, true);
              }
            },
            icon: const Icon(Icons.send_rounded),
            label: Text(
              loc.isArabic ? '\u0625\u0631\u0633\u0627\u0644' : 'Send',
            ),
          ),
        ],
      ),
    );
    final reply = replyController.text.trim();
    replyController.dispose();
    if (shouldSend != true || reply.isEmpty) return;

    final saved = await SupabaseService().replyToSupportTicket(
      ticketId: ticket['id'].toString(),
      reply: reply,
    );
    if (!mounted) return;
    if (saved) await _loadSupabaseAdminData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? (loc.isArabic
                    ? '\u062A\u0645 \u0625\u0631\u0633\u0627\u0644 \u0627\u0644\u0631\u062F'
                    : 'Reply sent successfully.')
              : (loc.isArabic
                    ? '\u062A\u0639\u0630\u0631 \u0625\u0631\u0633\u0627\u0644 \u0627\u0644\u0631\u062F'
                    : 'Could not send the reply.'),
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: saved ? Colors.green.shade700 : Colors.red,
      ),
    );
  }

  Widget _buildCourierApplicationsTab(
    ThemeData theme,
    AppLocalizations loc,
    Color primary,
  ) {
    if (_driverApplications.isEmpty) {
      return Center(
        child: Text(
          loc.isArabic
              ? 'لا توجد طلبات مندوبين حالياً'
              : 'No courier applications yet',
          style: TextStyle(color: theme.colorScheme.onSurface.withAlpha(150)),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSupabaseAdminData,
      child: _responsiveCardGrid(
        padding: const EdgeInsets.all(16),
        minCardWidth: 340,
        maxColumns: 2,
        spacing: 12,
        itemCount: _driverApplications.length,
        itemBuilder: (context, index) {
          final app = _driverApplications[index];
          final status = app['status']?.toString() ?? 'pending';
          final licenseUrl = app['license_image_url']?.toString();
          final statusColor = status == 'approved'
              ? const Color(0xFF10B981)
              : status == 'rejected'
              ? Colors.red
              : Colors.orange;

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: primary.withAlpha(20),
                        child: Icon(
                          Icons.delivery_dining_rounded,
                          color: primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          app['full_name']?.toString() ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Chip(
                        label: Text(
                          _applicationStatusTitle(status, loc.isArabic),
                          style: const TextStyle(fontSize: 10),
                        ),
                        side: BorderSide(color: statusColor.withAlpha(100)),
                        backgroundColor: statusColor.withAlpha(20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('${app['phone'] ?? ''} • ${app['city'] ?? ''}'),
                  const SizedBox(height: 4),
                  Text(
                    '${app['vehicle_type'] ?? 'car'} • ${app['experience_years'] ?? 0} years experience',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withAlpha(150),
                    ),
                  ),
                  if (licenseUrl != null && licenseUrl.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(licenseUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.description_outlined, size: 18),
                      label: Text(
                        loc.isArabic
                            ? 'عرض مستند الرخصة'
                            : 'View license document',
                      ),
                    ),
                  ],
                  if (status == 'pending') ...[
                    const Divider(height: 24),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => _updateDriverApplicationStatus(
                            app['id'].toString(),
                            'rejected',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                          child: Text(loc.isArabic ? 'رفض' : 'Reject'),
                        ),
                        ElevatedButton(
                          onPressed: () => _updateDriverApplicationStatus(
                            app['id'].toString(),
                            'approved',
                          ),
                          child: Text(loc.isArabic ? 'اعتماد' : 'Approve'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _updateDriverApplicationStatus(String id, String status) async {
    final success = await SupabaseService().updateDriverApplicationStatus(
      id,
      status,
    );
    if (!mounted) return;
    if (success) {
      setState(() {
        final index = _driverApplications.indexWhere(
          (app) => app['id']?.toString() == id,
        );
        if (index != -1) _driverApplications[index]['status'] = status;
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (AppLocalizations.of(context).isArabic
                    ? 'تم تحديث الطلب.'
                    : 'Application updated.')
              : (AppLocalizations.of(context).isArabic
                    ? 'تعذر تحديث الطلب.'
                    : 'Could not update application.'),
        ),
      ),
    );
  }

  String _applicationStatusTitle(String status, bool isArabic) {
    if (!isArabic) return status.toUpperCase();
    switch (status) {
      case 'approved':
        return 'معتمد';
      case 'rejected':
        return 'مرفوض';
      default:
        return 'قيد المراجعة';
    }
  }

  // ==========================================
  // TAB 6: BRAND, SERVICE TYPE & CONTACT SETTINGS
  // ==========================================
  Widget _buildPromoCodesTab(
    ThemeData theme,
    AppLocalizations loc,
    Color primary,
  ) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPromoCodeEditor(context),
        icon: const Icon(Icons.add),
        label: Text(loc.isArabic ? 'إنشاء رمز خصم' : 'Create promo code'),
      ),
      body: _isLoadingPromoCodes
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadPromoCodes,
              child: _promoCodes.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 140),
                        Icon(
                          Icons.local_offer_outlined,
                          size: 56,
                          color: primary.withAlpha(150),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            loc.isArabic
                                ? 'لا توجد رموز خصم بعد'
                                : 'No promo codes yet',
                          ),
                        ),
                      ],
                    )
                  : _responsiveCardGrid(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                      minCardWidth: 320,
                      maxColumns: 3,
                      spacing: 12,
                      itemCount: _promoCodes.length,
                      itemBuilder: (context, index) {
                        final promo = _promoCodes[index];
                        final expired =
                            promo.expiresAt != null &&
                            promo.expiresAt!.isBefore(DateTime.now());
                        final enabled = promo.isActive && !expired;
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              Icons.local_offer,
                              color: enabled ? primary : Colors.grey,
                            ),
                            title: Text(
                              promo.code,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${promo.discountPercent.toStringAsFixed(promo.discountPercent % 1 == 0 ? 0 : 1)}% • '
                              '${enabled ? (loc.isArabic ? 'فعال' : 'Active') : (loc.isArabic ? 'غير فعال' : 'Inactive')}'
                              '${promo.expiresAt == null ? '' : ' • ${promo.expiresAt!.toLocal().toString().split(' ').first}'}',
                            ),
                            trailing: Wrap(
                              spacing: 0,
                              children: [
                                IconButton(
                                  tooltip: loc.isArabic ? 'تعديل' : 'Edit',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () =>
                                      _showPromoCodeEditor(context, promo),
                                ),
                                IconButton(
                                  tooltip: loc.isArabic ? 'حذف' : 'Delete',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () async {
                                    final service = SupabaseService();
                                    final deleted = await service
                                        .deletePromoCode(promo.code);
                                    if (!mounted) return;
                                    if (deleted) {
                                      setState(
                                        () => _promoCodes.removeWhere(
                                          (item) => item.code == promo.code,
                                        ),
                                      );
                                    } else {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            service.lastPromoCodeError ??
                                                (loc.isArabic
                                                    ? 'تعذر حذف رمز الخصم.'
                                                    : 'Could not delete promo code.'),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  Future<void> _showPromoCodeEditor(
    BuildContext context, [
    PromoCodeModel? promo,
  ]) async {
    final loc = AppLocalizations.of(context);
    final codeController = TextEditingController(text: promo?.code ?? '');
    final discountController = TextEditingController(
      text: promo == null ? '' : promo.discountPercent.toString(),
    );
    final expiryController = TextEditingController(
      text: promo?.expiresAt == null
          ? ''
          : promo!.expiresAt!.toLocal().toString().split(' ').first,
    );
    var isActive = promo?.isActive ?? true;
    var isSaving = false;
    var errorText = '';

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            promo == null
                ? (loc.isArabic ? 'إنشاء رمز خصم' : 'Create promo code')
                : (loc.isArabic ? 'تعديل رمز الخصم' : 'Edit promo code'),
          ),
          content: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: codeController,
                    readOnly: promo != null,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: loc.isArabic ? 'رمز الخصم' : 'Promo code',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: discountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: loc.isArabic
                          ? 'نسبة الخصم (%)'
                          : 'Discount (%)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: expiryController,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: loc.isArabic
                          ? 'تاريخ الانتهاء (اختياري)'
                          : 'Expiry date (optional)',
                      hintText: 'YYYY-MM-DD',
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.calendar_month_outlined),
                        onPressed: () async {
                          final selected = await showDatePicker(
                            context: context,
                            initialDate:
                                promo?.expiresAt != null &&
                                    promo!.expiresAt!.isAfter(DateTime.now())
                                ? promo.expiresAt!
                                : DateTime.now().add(const Duration(days: 30)),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 3650),
                            ),
                          );
                          if (selected != null) {
                            expiryController.text = selected
                                .toIso8601String()
                                .split('T')
                                .first;
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(loc.isArabic ? 'فعال' : 'Active'),
                    value: isActive,
                    onChanged: (value) =>
                        setDialogState(() => isActive = value),
                  ),
                  if (errorText.isNotEmpty)
                    Text(errorText, style: const TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
              child: Text(loc.translate('cancel')),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final code = codeController.text.trim().toUpperCase();
                      final discount = double.tryParse(
                        discountController.text.trim(),
                      );
                      final expiryText = expiryController.text.trim();
                      final expiresAt = expiryText.isEmpty
                          ? null
                          : DateTime.tryParse('${expiryText}T23:59:59');
                      if (!RegExp(r'^[A-Z0-9_-]{3,30}$').hasMatch(code) ||
                          discount == null ||
                          discount <= 0 ||
                          discount > 100 ||
                          (expiryText.isNotEmpty && expiresAt == null)) {
                        setDialogState(
                          () => errorText = loc.isArabic
                              ? 'أدخل رمزاً صحيحاً ونسبة خصم بين 1 و100 وتاريخاً صالحاً.'
                              : 'Enter a valid code, a discount from 1 to 100, and a valid expiry date.',
                        );
                        return;
                      }
                      setDialogState(() {
                        isSaving = true;
                        errorText = '';
                      });
                      final service = SupabaseService();
                      final saved = await service.savePromoCode(
                        PromoCodeModel(
                          code: code,
                          discountPercent: discount,
                          isActive: isActive,
                          expiresAt: expiresAt,
                        ),
                        isNew: promo == null,
                      );
                      if (!dialogContext.mounted) return;
                      if (saved) {
                        Navigator.pop(dialogContext, true);
                      } else {
                        setDialogState(() {
                          isSaving = false;
                          errorText =
                              service.lastPromoCodeError ??
                              (loc.isArabic
                                  ? 'تعذر حفظ الرمز. تحقق من الاتصال وحاول مرة أخرى.'
                                  : 'Could not save the code. Check your connection and try again.');
                        });
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(loc.isArabic ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      codeController.dispose();
      discountController.dispose();
      expiryController.dispose();
      if (saved == true && mounted) _loadPromoCodes();
    });
  }

  Widget _buildServiceContactForm(
    ThemeData theme,
    AppLocalizations loc,
    Color primary,
    ThemeViewModel themeVM,
  ) {
    final isArabic = loc.isArabic;
    final requiredMessage = isArabic
        ? '\u0645\u0637\u0644\u0648\u0628'
        : 'Required';
    final emailMessage = isArabic
        ? '\u0623\u062f\u062e\u0644 \u0628\u0631\u064a\u062f\u0627\u064b \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u0627\u064b \u0635\u062d\u064a\u062d\u0627\u064b'
        : 'Enter a valid email address';

    InputDecoration decoration(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 19),
      filled: true,
      fillColor: theme.colorScheme.surfaceContainerHighest.withAlpha(55),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.6),
      ),
    );

    Widget responsivePair(Widget first, Widget second) => LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 560;
        final width = isWide
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(width: width, child: first),
            SizedBox(width: width, child: second),
          ],
        );
      },
    );

    Widget sectionHeading(IconData icon, String title, String description) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: primary.withAlpha(18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    final phoneKeyboard = TextInputType.phone;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _brandSettingsFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              sectionHeading(
                Icons.storefront_outlined,
                isArabic
                    ? '\u0646\u0648\u0639 \u0627\u0644\u062e\u062f\u0645\u0629 \u0648\u0647\u0648\u064a\u0629 \u0627\u0644\u0645\u0646\u0635\u0629'
                    : 'Service type & brand identity',
                isArabic
                    ? '\u0627\u062e\u062a\u0631 \u0646\u0634\u0627\u0637 \u0627\u0644\u0645\u0646\u0635\u0629 \u0648\u062d\u062f\u062b \u0627\u0633\u0645\u0647\u0627 \u0628\u0627\u0644\u0644\u063a\u062a\u064a\u0646.'
                    : 'Choose the platform’s business category and its bilingual display name.',
              ),
              DropdownButtonFormField<BusinessType>(
                initialValue: _selectedBusinessType,
                isExpanded: true,
                decoration: decoration(
                  isArabic
                      ? '\u0646\u0648\u0639 \u0627\u0644\u0646\u0634\u0627\u0637'
                      : 'Business category',
                  Icons.category_outlined,
                ),
                items: BusinessType.values
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(
                          isArabic ? type.titleAr : type.titleEn,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null)
                    setState(() => _selectedBusinessType = value);
                },
              ),
              const SizedBox(height: 18),
              responsivePair(
                TextFormField(
                  controller: _brandNameArCtrl,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.start,
                  decoration: decoration(
                    isArabic
                        ? '\u0627\u0633\u0645 \u0627\u0644\u062e\u062f\u0645\u0629 \u0628\u0627\u0644\u0639\u0631\u0628\u064a\u0629'
                        : 'Service name (Arabic)',
                    Icons.translate_rounded,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? requiredMessage
                      : null,
                  textInputAction: TextInputAction.next,
                ),
                TextFormField(
                  controller: _brandNameEnCtrl,
                  textDirection: TextDirection.ltr,
                  decoration: decoration(
                    isArabic
                        ? '\u0627\u0633\u0645 \u0627\u0644\u062e\u062f\u0645\u0629 \u0628\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629'
                        : 'Service name (English)',
                    Icons.translate_rounded,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? requiredMessage
                      : null,
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(height: 24),
              sectionHeading(
                Icons.photo_library_outlined,
                isArabic
                    ? 'صور بانر الصفحة الرئيسية (${_bannerImageUrls.length})'
                    : 'Home banner images (${_bannerImageUrls.length})',
                isArabic
                    ? 'ارفع عدة صور لإضافة شرائح جديدة أو احذف أي صورة لتقليل عددها.'
                    : 'Upload multiple photos to add slides or delete any photo to remove it.',
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 460;
                  final urlField = TextFormField(
                    controller: _bannerImageUrlCtrl,
                    keyboardType: TextInputType.url,
                    onChanged: (_) => setState(() {}),
                    decoration: decoration(
                      isArabic
                          ? 'أضف رابط صورة بانر'
                          : 'Add banner image URL',
                      Icons.link_rounded,
                    ),
                  );
                  final actionButtons = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filledTonal(
                        tooltip: isArabic ? 'إضافة الرابط' : 'Add URL',
                        icon: const Icon(Icons.add_rounded),
                        onPressed:
                            _isSavingBrandSettings ||
                                _bannerImageUrlCtrl.text.trim().isEmpty
                            ? null
                            : () {
                                final newUrl = _bannerImageUrlCtrl.text.trim();
                                setState(() {
                                  if (!_bannerImageUrls.contains(newUrl)) {
                                    _bannerImageUrls.add(newUrl);
                                  }
                                  _bannerImageUrlCtrl.clear();
                                });
                              },
                      ),
                      const SizedBox(width: 6),
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.upload_rounded, size: 18),
                        label: Text(
                          isArabic ? 'رفع صورة' : 'Upload',
                        ),
                        onPressed: _isSavingBrandSettings
                            ? null
                            : () async {
                                final url =
                                    await MediaService.pickAndUploadBrandBanner(
                                      context,
                                    );
                                if (url != null && mounted) {
                                  setState(() {
                                    if (!_bannerImageUrls.contains(url)) {
                                      _bannerImageUrls.add(url);
                                    }
                                  });
                                }
                              },
                      ),
                    ],
                  );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        urlField,
                        const SizedBox(height: 8),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: actionButtons,
                        ),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: urlField),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: actionButtons,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              if (_bannerImageUrls.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withAlpha(
                      55,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.outlineVariant.withAlpha(120),
                    ),
                  ),
                  child: Text(
                    isArabic
                        ? 'لا توجد صور بانر حالياً. ارفع صورة أو أضف رابطاً لإظهار السلايدر.'
                        : 'No banner images yet. Upload a photo or add a URL to show the slider.',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < _bannerImageUrls.length; i++)
                      SizedBox(
                        width: 104,
                        height: 104,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  _bannerImageUrls[i],
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              top: 4,
                              end: 4,
                              child: Material(
                                color: Colors.black54,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _isSavingBrandSettings
                                      ? null
                                      : () async {
                                          final oldUrl = _bannerImageUrls[i];
                                          final confirmed = await showDialog<bool>(
                                            context: context,
                                            builder: (dialogContext) => AlertDialog(
                                              title: Text(
                                                isArabic
                                                    ? 'حذف صورة البانر؟'
                                                    : 'Delete banner image?',
                                              ),
                                              content: Text(
                                                isArabic
                                                    ? 'ستتم إزالة هذه الصورة من السلايدر.'
                                                    : 'This photo will be removed from the banner slider.',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () => Navigator.pop(
                                                    dialogContext,
                                                    false,
                                                  ),
                                                  child: Text(
                                                    isArabic
                                                        ? 'إلغاء'
                                                        : 'Cancel',
                                                  ),
                                                ),
                                                FilledButton(
                                                  onPressed: () => Navigator.pop(
                                                    dialogContext,
                                                    true,
                                                  ),
                                                  child: Text(
                                                    isArabic
                                                        ? 'حذف'
                                                        : 'Delete',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (confirmed != true || !mounted) {
                                            return;
                                          }
                                          final updated = List<String>.from(
                                            _bannerImageUrls,
                                          )..removeAt(i);
                                          setState(
                                            () =>
                                                _isSavingBrandSettings = true,
                                          );
                                          final saved = await themeVM
                                              .updateCustomBrand(
                                                bannerImageUrls: updated,
                                              );
                                          if (saved) {
                                            await SupabaseService()
                                                .deleteBrandBanner(oldUrl);
                                          }
                                          if (!mounted) return;
                                          setState(() {
                                            _isSavingBrandSettings = false;
                                            if (saved) {
                                              _bannerImageUrls = updated;
                                            }
                                          });
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                saved
                                                    ? (isArabic
                                                          ? 'تم حذف صورة البانر.'
                                                          : 'Banner image deleted.')
                                                    : (isArabic
                                                          ? 'تعذر حذف صورة البانر.'
                                                          : 'Could not delete banner image.'),
                                              ),
                                              backgroundColor: saved
                                                  ? const Color(0xFF10B981)
                                                  : Colors.red,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        },
                                  child: const Padding(
                                    padding: EdgeInsets.all(5),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              bottom: 4,
                              start: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 24),
              sectionHeading(
                Icons.support_agent_rounded,
                isArabic
                    ? '\u0645\u0639\u0644\u0648\u0645\u0627\u062a \u0627\u0644\u062a\u0648\u0627\u0635\u0644'
                    : 'Contact information',
                isArabic
                    ? '\u0623\u0636\u0641 \u0642\u0646\u0648\u0627\u062a \u0627\u0644\u062a\u0648\u0627\u0635\u0644 \u0627\u0644\u0638\u0627\u0647\u0631\u0629 \u0644\u0644\u0639\u0645\u0644\u0627\u0621.'
                    : 'Add the customer-facing support channels for your platform.',
              ),
              responsivePair(
                TextFormField(
                  controller: _hotlineCtrl,
                  keyboardType: phoneKeyboard,
                  textDirection: TextDirection.ltr,
                  decoration: decoration(
                    loc.translate('hotline'),
                    Icons.phone_in_talk_rounded,
                  ),
                ),
                TextFormField(
                  controller: _whatsappCtrl,
                  keyboardType: phoneKeyboard,
                  textDirection: TextDirection.ltr,
                  decoration: decoration(
                    loc.translate('whatsapp'),
                    Icons.chat_rounded,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: decoration(
                  loc.translate('email'),
                  Icons.email_outlined,
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) return null;
                  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
                      ? null
                      : emailMessage;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressCtrl,
                textDirection: TextDirection.rtl,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                minLines: 1,
                decoration: decoration(
                  isArabic
                      ? '\u0639\u0646\u0648\u0627\u0646 \u0627\u0644\u0645\u0642\u0631'
                      : 'Business address',
                  Icons.location_on_outlined,
                ),
              ),
              const SizedBox(height: 24),
              sectionHeading(
                Icons.receipt_long_outlined,
                isArabic
                    ? '\u0631\u0633\u0648\u0645 \u0627\u0644\u0637\u0644\u0628'
                    : 'Order charges',
                isArabic
                    ? '\u062D\u062F\u062F \u0631\u0633\u0648\u0645 \u0627\u0644\u062A\u0648\u0635\u064A\u0644 \u0648\u0646\u0633\u0628\u0629 \u0636\u0631\u064A\u0628\u0629 \u0627\u0644\u0642\u064A\u0645\u0629 \u0627\u0644\u0645\u0636\u0627\u0641\u0629.'
                    : 'Set the delivery fee and VAT applied to customer orders.',
              ),
              responsivePair(
                TextFormField(
                  controller: _deliveryFeeCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: decoration(
                    isArabic
                        ? '\u0631\u0633\u0648\u0645 \u0627\u0644\u062A\u0648\u0635\u064A\u0644 (\u062C\u0646\u064A\u0647)'
                        : 'Delivery fee (EGP)',
                    Icons.local_shipping_outlined,
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    return amount == null || amount < 0
                        ? (isArabic
                              ? '\u0623\u062F\u062E\u0644 \u0645\u0628\u0644\u063A\u0627\u064B \u0635\u062D\u064A\u062D\u0627\u064B'
                              : 'Enter a valid non-negative amount')
                        : null;
                  },
                ),
                TextFormField(
                  controller: _vatPercentageCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: decoration(
                    isArabic
                        ? '\u0646\u0633\u0628\u0629 \u0636\u0631\u064A\u0628\u0629 \u0627\u0644\u0642\u064A\u0645\u0629 \u0627\u0644\u0645\u0636\u0627\u0641\u0629 (%)'
                        : 'VAT percentage (%)',
                    Icons.percent_rounded,
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    return amount == null || amount < 0 || amount > 100
                        ? (isArabic
                              ? '\u0623\u062F\u062E\u0644 \u0646\u0633\u0628\u0629 \u0628\u064A\u0646 0 \u0648100'
                              : 'Enter a percentage from 0 to 100')
                        : null;
                  },
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: _isSavingBrandSettings
                      ? null
                      : () async {
                          if (!(_brandSettingsFormKey.currentState
                                  ?.validate() ??
                              false))
                            return;
                          setState(() => _isSavingBrandSettings = true);
                          final saved = await themeVM.updateCustomBrand(
                            brandNameAr: _brandNameArCtrl.text.trim(),
                            brandNameEn: _brandNameEnCtrl.text.trim(),
                            businessType: _selectedBusinessType,
                            hotline: _hotlineCtrl.text.trim(),
                            whatsappNumber: _whatsappCtrl.text.trim(),
                            email: _emailCtrl.text.trim(),
                            addressAr: _addressCtrl.text.trim(),
                            deliveryFee: double.parse(
                              _deliveryFeeCtrl.text.trim(),
                            ),
                            vatPercentage: double.parse(
                              _vatPercentageCtrl.text.trim(),
                            ),
                            bannerImageUrls: List<String>.from(
                              _bannerImageUrls,
                            ),
                          );
                          if (!mounted) return;
                          if (saved) {
                            Provider.of<CartViewModel>(
                              context,
                              listen: false,
                            ).setStorePricing(
                              deliveryFee: double.parse(
                                _deliveryFeeCtrl.text.trim(),
                              ),
                              vatPercentage: double.parse(
                                _vatPercentageCtrl.text.trim(),
                              ),
                            );
                          }
                          setState(() => _isSavingBrandSettings = false);
                          final message = saved
                              ? (isArabic
                                    ? '\u062a\u0645 \u062d\u0641\u0638 \u0625\u0639\u062f\u0627\u062f\u0627\u062a \u0627\u0644\u062e\u062f\u0645\u0629 \u0648\u0627\u0644\u062a\u0648\u0627\u0635\u0644 \u0628\u0646\u062c\u0627\u062d.'
                                    : 'Service and contact settings saved.')
                              : (themeVM.brandSettingsError ??
                                    'Could not save settings. Please try again.');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(message),
                              backgroundColor: saved
                                  ? const Color(0xFF10B981)
                                  : Colors.red,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                  icon: _isSavingBrandSettings
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    _isSavingBrandSettings
                        ? (isArabic
                              ? '\u062c\u0627\u0631\u064a \u0627\u0644\u062d\u0641\u0638...'
                              : 'Saving...')
                        : loc.translate('save_changes'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrandSettingsTab(
    ThemeData theme,
    AppLocalizations loc,
    Color primary,
  ) {
    final themeVM = Provider.of<ThemeViewModel>(context);

    final brandSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Service Type & Brand Customizer Header
        Text(
          loc.isArabic
              ? '\u062a\u062e\u0635\u064a\u0635 \u0646\u0648\u0639 \u0627\u0644\u062e\u062f\u0645\u0629 \u0648\u0647\u0648\u064a\u0629 \u0627\u0644\u0645\u0646\u0635\u0629'
              : 'Customize Service Type & Brand',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text(
          loc.isArabic
              ? '\u062d\u062f\u062b \u0646\u0648\u0639 \u0627\u0644\u062e\u062f\u0645\u0629 \u0648\u0627\u0633\u0645 \u0627\u0644\u0645\u0646\u0635\u0629 \u0648\u0628\u064a\u0627\u0646\u0627\u062a \u0627\u0644\u062a\u0648\u0627\u0635\u0644.'
              : 'Instantly update tempMarket service type, brand title, and contact details',
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurface.withAlpha(140),
          ),
        ),
        const SizedBox(height: 16),
        _buildServiceContactForm(theme, loc, primary, themeVM),
      ],
    );

    final notificationSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // PUSH NOTIFICATIONS BROADCAST SECTION
        Text(
          loc.isArabic
              ? 'بث إشعار عام للمستخدمين'
              : 'Send Notification to Users',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text(
          loc.isArabic
              ? 'إرسال إشعار فوري لجميع المستخدمين لحثهم على عروض جديدة أو تنبيهات عامة'
              : 'Send an instant notification to all users',
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurface.withAlpha(140),
          ),
        ),
        const SizedBox(height: 16),

        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                TextField(
                  controller: _notifTitleArCtrl,
                  decoration: InputDecoration(
                    labelText: loc.isArabic
                        ? 'عنوان الإشعار (عربي)'
                        : 'Notification Title (AR)',
                    hintText: 'مثال: خصم 20% لفترة محدودة!',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notifBodyArCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: loc.isArabic
                        ? 'نص الإشعار (عربي)'
                        : 'Notification Body (AR)',
                    hintText:
                        'اغتنم فرصة العروض الحصرية على كافة المنتجات اليوم...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B5CF6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isSendingNotif
                        ? null
                        : () async {
                            final title = _notifTitleArCtrl.text.trim();
                            final body = _notifBodyArCtrl.text.trim();
                            if (title.isEmpty || body.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    loc.isArabic
                                        ? 'يرجى كتابة عنوان ونص الإشعار'
                                        : 'Please enter title and body',
                                  ),
                                ),
                              );
                              return;
                            }

                            setState(() => _isSendingNotif = true);
                            final messenger = ScaffoldMessenger.of(context);
                            final successText = loc.isArabic
                                ? 'تم إرسال الإشعار بنجاح!'
                                : 'Notification sent successfully!';
                            final failText = loc.isArabic
                                ? 'فشل إرسال الإشعار، تأكد من الاتصال'
                                : 'Failed to send notification';

                            final notif = NotificationModel(
                              id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
                              titleAr: title,
                              titleEn: title,
                              bodyAr: body,
                              bodyEn: body,
                              timestamp: DateTime.now(),
                              isRead: false,
                              type: NotificationType.promo,
                            );

                            final success = await SupabaseService()
                                .insertNotification(notif);
                            if (!mounted) return;
                            setState(() => _isSendingNotif = false);

                            if (success) {
                              _notifTitleArCtrl.clear();
                              _notifBodyArCtrl.clear();
                            }
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(success ? successText : failText),
                                backgroundColor: success
                                    ? const Color(0xFF10B981)
                                    : Colors.red,
                              ),
                            );
                          },
                    icon: _isSendingNotif
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                    label: Text(
                      loc.isArabic
                          ? 'إرسال الإشعار لجميع المستخدمين'
                          : 'Send Push Notification',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 1040) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: brandSection),
                const SizedBox(width: 20),
                Expanded(flex: 2, child: notificationSection),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              brandSection,
              const SizedBox(height: 24),
              notificationSection,
              const SizedBox(height: 30),
            ],
          );
        },
      ),
    );
  }

  // ==========================================
  // MODAL: ADD PRODUCT TO SUPABASE
  // ==========================================
  void _showAddProductModal(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final productsVM = Provider.of<ProductsViewModel>(context, listen: false);
    final formKey = GlobalKey<FormState>();
    final nameArCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    final descriptionArCtrl = TextEditingController();
    final descriptionEnCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final oldPriceCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '100');
    final unitArCtrl = TextEditingController(text: '\u0642\u0637\u0639\u0629');
    final unitEnCtrl = TextEditingController(text: 'Piece');
    final specsArCtrl = TextEditingController();
    final specsEnCtrl = TextEditingController();
    final pickedImages = <({Uint8List bytes, String name})>[];
    final requiredMessage = loc.isArabic
        ? '\u0645\u0637\u0644\u0648\u0628'
        : 'Required';
    final invalidPriceMessage = loc.isArabic
        ? '\u0623\u062f\u062e\u0644 \u0633\u0639\u0631\u0627\u064b \u0635\u062d\u064a\u062d\u0627\u064b \u0623\u0643\u0628\u0631 \u0645\u0646 \u0635\u0641\u0631'
        : 'Enter a valid price greater than zero';
    var businessType = _selectedBusinessType.name;
    var selectedCategoryId = productsVM.allCategories.isNotEmpty
        ? productsVM.allCategories.first.id
        : null;
    var isInStock = true;
    var isFeatured = false;
    var isSaving = false;
    final isArabic = loc.isArabic;

    String text(String english, String arabic) => isArabic ? arabic : english;

    Map<String, String> parseSpecifications(String value) {
      final result = <String, String>{};
      for (final line in value.split('\n')) {
        final separator = line.indexOf(':');
        if (separator <= 0) continue;
        final key = line.substring(0, separator).trim();
        final detail = line.substring(separator + 1).trim();
        if (key.isNotEmpty && detail.isNotEmpty) result[key] = detail;
      }
      return result;
    }

    InputDecoration decoration(String label, IconData icon) =>
        InputDecoration(labelText: label, prefixIcon: Icon(icon));

    Widget field(
      TextEditingController controller,
      String label, {
      IconData? icon,
      TextInputType? keyboardType,
      TextDirection? direction,
      int maxLines = 1,
      String? Function(String?)? validator,
    }) => TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textDirection: direction,
      maxLines: maxLines,
      minLines: maxLines == 1 ? 1 : null,
      decoration: decoration(label, icon ?? Icons.edit_outlined),
      validator: validator,
    );

    Widget pair(Widget first, Widget second) => LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 620;
        final width = isWide
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(width: width, child: first),
            SizedBox(width: width, child: second),
          ],
        );
      },
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (formContext, setModalState) {
          final categories = productsVM.allCategories;
          final colors = Theme.of(formContext).colorScheme;
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 14,
              bottom: MediaQuery.viewInsetsOf(formContext).bottom + 16,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 760,
                  maxHeight: MediaQuery.sizeOf(formContext).height * 0.88,
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    children: [
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.outlineVariant,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: colors.primary.withAlpha(18),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              Icons.add_box_rounded,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              text(
                                'Add product',
                                '\u0625\u0636\u0627\u0641\u0629 \u0645\u0646\u062a\u062c',
                              ),
                              style: Theme.of(formContext).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          IconButton(
                            tooltip: text(
                              'Close',
                              '\u0625\u063a\u0644\u0627\u0642',
                            ),
                            onPressed: isSaving
                                ? null
                                : () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                text(
                                  'Product photos',
                                  '\u0635\u0648\u0631 \u0627\u0644\u0645\u0646\u062a\u062c',
                                ),
                                style: Theme.of(formContext)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ...pickedImages.asMap().entries.map(
                                    (entry) => SizedBox(
                                      width: 84,
                                      height: 84,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            child: Image.memory(
                                              entry.value.bytes,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          Positioned(
                                            right: 2,
                                            top: 2,
                                            child: IconButton.filledTonal(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              tooltip: text(
                                                'Remove photo',
                                                '\u062d\u0630\u0641 \u0627\u0644\u0635\u0648\u0631\u0629',
                                              ),
                                              onPressed: () => setModalState(
                                                () => pickedImages.removeAt(
                                                  entry.key,
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (pickedImages.length < 7)
                                    SizedBox(
                                      width: 84,
                                      height: 84,
                                      child: OutlinedButton(
                                        onPressed: isSaving
                                            ? null
                                            : () async {
                                                final picked =
                                                    await MediaService.pickProductImage(
                                                      formContext,
                                                    );
                                                if (picked != null &&
                                                    formContext.mounted) {
                                                  setModalState(
                                                    () => pickedImages.add((
                                                      bytes: picked.bytes,
                                                      name: picked.name,
                                                    )),
                                                  );
                                                }
                                              },
                                        style: OutlinedButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.add_photo_alternate_outlined,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                text(
                                  'Add up to 7 photos. The first photo is used as the cover.',
                                  '\u0623\u0636\u0641 \u062d\u062a\u0649 7 \u0635\u0648\u0631. \u0627\u0644\u0635\u0648\u0631\u0629 \u0627\u0644\u0623\u0648\u0644\u0649 \u0647\u064a \u0635\u0648\u0631\u0629 \u0627\u0644\u063a\u0644\u0627\u0641.',
                                ),
                                style: Theme.of(
                                  formContext,
                                ).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 18),
                              pair(
                                field(
                                  nameArCtrl,
                                  text(
                                    'Product name (Arabic)',
                                    '\u0627\u0633\u0645 \u0627\u0644\u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
                                  ),
                                  direction: TextDirection.rtl,
                                  icon: Icons.translate_rounded,
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? requiredMessage
                                      : null,
                                ),
                                field(
                                  nameEnCtrl,
                                  text(
                                    'Product name (English)',
                                    '\u0627\u0633\u0645 \u0627\u0644\u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629',
                                  ),
                                  direction: TextDirection.ltr,
                                  icon: Icons.translate_rounded,
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? requiredMessage
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 12),
                              field(
                                descriptionArCtrl,
                                text(
                                  'Description (Arabic)',
                                  '\u0627\u0644\u0648\u0635\u0641 \u0628\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
                                ),
                                direction: TextDirection.rtl,
                                maxLines: 3,
                                icon: Icons.notes_rounded,
                              ),
                              const SizedBox(height: 12),
                              field(
                                descriptionEnCtrl,
                                text(
                                  'Description (English)',
                                  '\u0627\u0644\u0648\u0635\u0641 \u0628\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629',
                                ),
                                direction: TextDirection.ltr,
                                maxLines: 3,
                                icon: Icons.notes_rounded,
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                initialValue:
                                    categories.any(
                                      (item) => item.id == selectedCategoryId,
                                    )
                                    ? selectedCategoryId
                                    : null,
                                isExpanded: true,
                                decoration: decoration(
                                  text(
                                    'Category',
                                    '\u0627\u0644\u062a\u0635\u0646\u064a\u0641',
                                  ),
                                  Icons.category_outlined,
                                ),
                                items: categories
                                    .map(
                                      (category) => DropdownMenuItem(
                                        value: category.id,
                                        child: Text(
                                          category.localizedName(isArabic),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null)
                                    setModalState(
                                      () => selectedCategoryId = value,
                                    );
                                },
                                validator: (value) =>
                                    value == null ? requiredMessage : null,
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                initialValue: businessType,
                                isExpanded: true,
                                decoration: decoration(
                                  text(
                                    'Business type',
                                    '\u0646\u0648\u0639 \u0627\u0644\u0646\u0634\u0627\u0637',
                                  ),
                                  Icons.storefront_outlined,
                                ),
                                items: BusinessType.values
                                    .map(
                                      (type) => DropdownMenuItem(
                                        value: type.name,
                                        child: Text(
                                          isArabic
                                              ? type.titleAr
                                              : type.titleEn,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null)
                                    setModalState(() => businessType = value);
                                },
                              ),
                              const SizedBox(height: 12),
                              pair(
                                field(
                                  priceCtrl,
                                  loc.translate('price'),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  icon: Icons.payments_outlined,
                                  validator: (value) {
                                    final price = double.tryParse(
                                      value?.trim() ?? '',
                                    );
                                    return price == null || price <= 0
                                        ? invalidPriceMessage
                                        : null;
                                  },
                                ),
                                field(
                                  oldPriceCtrl,
                                  text(
                                    'Original price (optional offer)',
                                    '\u0627\u0644\u0633\u0639\u0631 \u0642\u0628\u0644 \u0627\u0644\u062e\u0635\u0645 \u0644\u0644\u0639\u0631\u0636',
                                  ),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  icon: Icons.sell_outlined,
                                  validator: (value) {
                                    final raw = value?.trim() ?? '';
                                    if (raw.isEmpty) return null;
                                    final old = double.tryParse(raw);
                                    final price = double.tryParse(
                                      priceCtrl.text.trim(),
                                    );
                                    return old == null ||
                                            price == null ||
                                            old <= price
                                        ? text(
                                            'Must be greater than the sale price',
                                            '\u064a\u062c\u0628 \u0623\u0646 \u064a\u0643\u0648\u0646 \u0623\u0643\u0628\u0631 \u0645\u0646 \u0633\u0639\u0631 \u0627\u0644\u0628\u064a\u0639',
                                          )
                                        : null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              pair(
                                field(
                                  stockCtrl,
                                  text(
                                    'Stock quantity',
                                    '\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u062e\u0632\u0648\u0646',
                                  ),
                                  keyboardType: TextInputType.number,
                                  icon: Icons.inventory_2_outlined,
                                  validator: (value) {
                                    final stock = int.tryParse(
                                      value?.trim() ?? '',
                                    );
                                    return stock == null || stock < 0
                                        ? text(
                                            'Enter a valid quantity',
                                            '\u0623\u062f\u062e\u0644 \u0643\u0645\u064a\u0629 \u0635\u062d\u064a\u062d\u0629',
                                          )
                                        : null;
                                  },
                                ),
                                field(
                                  unitArCtrl,
                                  text(
                                    'Unit (Arabic)',
                                    '\u0648\u062d\u062f\u0629 \u0627\u0644\u0642\u064a\u0627\u0633 \u0628\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
                                  ),
                                  direction: TextDirection.rtl,
                                  icon: Icons.straighten_rounded,
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? requiredMessage
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 12),
                              field(
                                unitEnCtrl,
                                text(
                                  'Unit (English)',
                                  '\u0648\u062d\u062f\u0629 \u0627\u0644\u0642\u064a\u0627\u0633 \u0628\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629',
                                ),
                                direction: TextDirection.ltr,
                                icon: Icons.straighten_rounded,
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? requiredMessage
                                    : null,
                              ),
                              const SizedBox(height: 10),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  text(
                                    'Available for purchase',
                                    '\u0645\u062a\u0627\u062d \u0644\u0644\u0634\u0631\u0627\u0621',
                                  ),
                                ),
                                value: isInStock,
                                onChanged: (value) =>
                                    setModalState(() => isInStock = value),
                              ),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  text(
                                    'Featured product',
                                    '\u0645\u0646\u062a\u062c \u0645\u0645\u064a\u0632',
                                  ),
                                ),
                                value: isFeatured,
                                onChanged: (value) =>
                                    setModalState(() => isFeatured = value),
                              ),
                              field(
                                specsArCtrl,
                                text(
                                  'Specifications (Arabic)',
                                  '\u0627\u0644\u0645\u0648\u0627\u0635\u0641\u0627\u062a \u0628\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
                                ),
                                direction: TextDirection.rtl,
                                maxLines: 4,
                                icon: Icons.list_alt_rounded,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                text(
                                  'Use one line per item: name: value.',
                                  '\u0627\u0643\u062a\u0628 \u0643\u0644 \u0645\u0648\u0627\u0635\u0641\u0629 \u0641\u064a \u0633\u0637\u0631: \u0627\u0644\u0627\u0633\u0645: \u0627\u0644\u0642\u064a\u0645\u0629.',
                                ),
                                style: Theme.of(
                                  formContext,
                                ).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              field(
                                specsEnCtrl,
                                text(
                                  'Specifications (English)',
                                  '\u0627\u0644\u0645\u0648\u0627\u0635\u0641\u0627\u062a \u0628\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629',
                                ),
                                direction: TextDirection.ltr,
                                maxLines: 4,
                                icon: Icons.list_alt_rounded,
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (!(formKey.currentState?.validate() ??
                                      false))
                                    return;
                                  if (pickedImages.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          text(
                                            'Add at least one product photo.',
                                            '\u0623\u0636\u0641 \u0635\u0648\u0631\u0629 \u0648\u0627\u062d\u062f\u0629 \u0639\u0644\u0649 \u0627\u0644\u0623\u0642\u0644.',
                                          ),
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  setModalState(() => isSaving = true);
                                  final price = double.parse(
                                    priceCtrl.text.trim(),
                                  );
                                  final oldPriceText = oldPriceCtrl.text.trim();
                                  final newProduct = ProductModel(
                                    id: 'prod_${DateTime.now().millisecondsSinceEpoch}',
                                    nameAr: nameArCtrl.text.trim(),
                                    nameEn: nameEnCtrl.text.trim(),
                                    descriptionAr: descriptionArCtrl.text
                                        .trim(),
                                    descriptionEn: descriptionEnCtrl.text
                                        .trim(),
                                    price: price,
                                    oldPrice: double.tryParse(oldPriceText),
                                    categoryId: selectedCategoryId!,
                                    businessType: businessType,
                                    images: const [],
                                    inStock: isInStock,
                                    stockCount: int.parse(
                                      stockCtrl.text.trim(),
                                    ),
                                    unitAr: unitArCtrl.text.trim(),
                                    unitEn: unitEnCtrl.text.trim(),
                                    specificationsAr: parseSpecifications(
                                      specsArCtrl.text,
                                    ),
                                    specificationsEn: parseSpecifications(
                                      specsEnCtrl.text,
                                    ),
                                    isFeatured: isFeatured,
                                  );
                                  final success = await productsVM
                                      .addProductToSupabase(
                                        newProduct,
                                        imageBytesList: pickedImages
                                            .map((image) => image.bytes)
                                            .toList(),
                                        imageFileNames: pickedImages
                                            .map((image) => image.name)
                                            .toList(),
                                      );
                                  if (!mounted || !formContext.mounted) return;
                                  if (success) {
                                    Navigator.pop(sheetContext);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          text(
                                            'Product added successfully.',
                                            '\u062a\u0645 \u0625\u0636\u0627\u0641\u0629 \u0627\u0644\u0645\u0646\u062a\u062c \u0628\u0646\u062c\u0627\u062d.',
                                          ),
                                        ),
                                        backgroundColor: const Color(
                                          0xFF10B981,
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  } else {
                                    setModalState(() => isSaving = false);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          productsVM.errorMessage ??
                                              text(
                                                'Could not add product.',
                                                '\u062a\u0639\u0630\u0631 \u0625\u0636\u0627\u0641\u0629 \u0627\u0644\u0645\u0646\u062a\u062c.',
                                              ),
                                        ),
                                        backgroundColor: Colors.red,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                },
                          icon: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.add_rounded),
                          label: Text(
                            isSaving
                                ? text(
                                    'Adding product...',
                                    '\u062c\u0627\u0631\u064a \u0625\u0636\u0627\u0641\u0629 \u0627\u0644\u0645\u0646\u062a\u062c...',
                                  )
                                : text(
                                    'Add product',
                                    '\u0625\u0636\u0627\u0641\u0629 \u0645\u0646\u062a\u062c',
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        nameArCtrl.dispose();
        nameEnCtrl.dispose();
        descriptionArCtrl.dispose();
        descriptionEnCtrl.dispose();
        priceCtrl.dispose();
        oldPriceCtrl.dispose();
        stockCtrl.dispose();
        unitArCtrl.dispose();
        unitEnCtrl.dispose();
        specsArCtrl.dispose();
        specsEnCtrl.dispose();
      });
    });
  }

  // DIALOG: EDIT PRODUCT IN SUPABASE
  // ==========================================
  void _showEditProductDialog(BuildContext context, ProductModel product) {
    final loc = AppLocalizations.of(context);
    final productsVM = Provider.of<ProductsViewModel>(context, listen: false);
    final formKey = GlobalKey<FormState>();
    final nameArCtrl = TextEditingController(text: product.nameAr);
    final nameEnCtrl = TextEditingController(text: product.nameEn);
    final descriptionArCtrl = TextEditingController(
      text: product.descriptionAr,
    );
    final descriptionEnCtrl = TextEditingController(
      text: product.descriptionEn,
    );
    final priceCtrl = TextEditingController(text: product.price.toString());
    final oldPriceCtrl = TextEditingController(
      text: product.oldPrice?.toString() ?? '',
    );
    final stockCtrl = TextEditingController(
      text: product.stockCount.toString(),
    );
    final unitArCtrl = TextEditingController(text: product.unitAr);
    final unitEnCtrl = TextEditingController(text: product.unitEn);
    final specsArCtrl = TextEditingController(
      text: product.specificationsAr.entries
          .map((e) => '${e.key}: ${e.value}')
          .join('\n'),
    );
    final specsEnCtrl = TextEditingController(
      text: product.specificationsEn.entries
          .map((e) => '${e.key}: ${e.value}')
          .join('\n'),
    );
    final keptImages = List<String>.from(product.images);
    final pendingImages = <({Uint8List bytes, String name})>[];
    final availableBusinessTypes = BusinessType.values
        .map((type) => type.name)
        .toList();
    var selectedCategoryId = product.categoryId;
    var selectedBusinessType = product.businessType;
    var isInStock = product.inStock;
    var isFeatured = product.isFeatured;
    var isSaving = false;
    final isArabic = loc.isArabic;
    final requiredMessage = isArabic
        ? '\u0645\u0637\u0644\u0648\u0628'
        : 'Required';
    final invalidPriceMessage = isArabic
        ? '\u0623\u062f\u062e\u0644 \u0633\u0639\u0631\u0627\u064b \u0635\u062d\u064a\u062d\u0627\u064b \u0623\u0643\u0628\u0631 \u0645\u0646 \u0635\u0641\u0631'
        : 'Enter a valid price greater than zero';
    final invalidStockMessage = isArabic
        ? '\u0623\u062f\u062e\u0644 \u0643\u0645\u064a\u0629 \u0635\u0627\u0644\u062d\u0629 \u0644\u0644\u0645\u062e\u0632\u0648\u0646'
        : 'Enter a valid stock quantity';
    String text(String english, String arabic) => isArabic ? arabic : english;

    Map<String, String> parseSpecifications(String value) {
      final result = <String, String>{};
      for (final line in value.split('\n')) {
        final separator = line.indexOf(':');
        if (separator <= 0) continue;
        final key = line.substring(0, separator).trim();
        final detail = line.substring(separator + 1).trim();
        if (key.isNotEmpty && detail.isNotEmpty) result[key] = detail;
      }
      return result;
    }

    Widget field(
      TextEditingController controller,
      String label, {
      IconData? icon,
      TextInputType? keyboardType,
      TextDirection? direction,
      int maxLines = 1,
      String? Function(String?)? validator,
      TextInputAction? action,
    }) => TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textDirection: direction,
      maxLines: maxLines,
      minLines: maxLines == 1 ? 1 : null,
      textInputAction: action,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon),
        alignLabelWithHint: maxLines > 1,
      ),
      validator: validator,
    );

    Widget imageTile({
      required Widget image,
      required VoidCallback onRemove,
      required String label,
    }) => SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: image),
          Positioned(
            right: 3,
            top: 3,
            child: IconButton.filledTonal(
              tooltip: label,
              visualDensity: VisualDensity.compact,
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, size: 16),
            ),
          ),
        ],
      ),
    );

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (formContext, setDialogState) {
          final categories = productsVM.categories;
          final validCategory =
              categories.any((item) => item.id == selectedCategoryId)
              ? selectedCategoryId
              : null;
          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  Icons.edit_note_rounded,
                  color: Theme.of(formContext).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text(
                      'Edit product details',
                      '\u062a\u0639\u062f\u064a\u0644 \u0628\u064a\u0627\u0646\u0627\u062a \u0627\u0644\u0645\u0646\u062a\u062c',
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: MediaQuery.sizeOf(formContext).width < 680
                  ? MediaQuery.sizeOf(formContext).width * 0.82
                  : 620,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(formContext).height * 0.68,
                ),
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            text(
                              'Product photos',
                              '\u0635\u0648\u0631 \u0627\u0644\u0645\u0646\u062a\u062c',
                            ),
                            style: Theme.of(formContext).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ...keptImages.asMap().entries.map(
                              (entry) => imageTile(
                                label: text(
                                  'Remove photo',
                                  '\u062d\u0630\u0641 \u0627\u0644\u0635\u0648\u0631\u0629',
                                ),
                                image: Image.network(
                                  entry.value,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: Theme.of(
                                      formContext,
                                    ).colorScheme.surfaceContainerHighest,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                    ),
                                  ),
                                ),
                                onRemove: () => setDialogState(
                                  () => keptImages.removeAt(entry.key),
                                ),
                              ),
                            ),
                            ...pendingImages.asMap().entries.map(
                              (entry) => imageTile(
                                label: text(
                                  'Remove photo',
                                  '\u062d\u0630\u0641 \u0627\u0644\u0635\u0648\u0631\u0629',
                                ),
                                image: Image.memory(
                                  entry.value.bytes,
                                  fit: BoxFit.cover,
                                ),
                                onRemove: () => setDialogState(
                                  () => pendingImages.removeAt(entry.key),
                                ),
                              ),
                            ),
                            if (keptImages.length + pendingImages.length < 7)
                              SizedBox(
                                width: 84,
                                height: 84,
                                child: OutlinedButton(
                                  onPressed: isSaving
                                      ? null
                                      : () async {
                                          final picked =
                                              await MediaService.pickProductImage(
                                                formContext,
                                              );
                                          if (picked == null ||
                                              !formContext.mounted)
                                            return;
                                          setDialogState(
                                            () => pendingImages.add((
                                              bytes: picked.bytes,
                                              name: picked.name,
                                            )),
                                          );
                                        },
                                  style: OutlinedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.add_photo_alternate_outlined,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        field(
                          nameArCtrl,
                          text(
                            'Product name (Arabic)',
                            '\u0627\u0633\u0645 \u0627\u0644\u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
                          ),
                          direction: TextDirection.rtl,
                          icon: Icons.translate_rounded,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? requiredMessage
                              : null,
                          action: TextInputAction.next,
                        ),
                        const SizedBox(height: 12),
                        field(
                          nameEnCtrl,
                          text(
                            'Product name (English)',
                            '\u0627\u0633\u0645 \u0627\u0644\u0645\u0646\u062a\u062c \u0628\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629',
                          ),
                          direction: TextDirection.ltr,
                          icon: Icons.translate_rounded,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? requiredMessage
                              : null,
                          action: TextInputAction.next,
                        ),
                        const SizedBox(height: 12),
                        field(
                          descriptionArCtrl,
                          text(
                            'Description (Arabic)',
                            '\u0627\u0644\u0648\u0635\u0641 \u0628\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
                          ),
                          direction: TextDirection.rtl,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 12),
                        field(
                          descriptionEnCtrl,
                          text(
                            'Description (English)',
                            '\u0627\u0644\u0648\u0635\u0641 \u0628\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629',
                          ),
                          direction: TextDirection.ltr,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: validCategory,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: text(
                              'Category',
                              '\u0627\u0644\u062a\u0635\u0646\u064a\u0641',
                            ),
                            prefixIcon: const Icon(Icons.category_outlined),
                          ),
                          items: categories
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category.id,
                                  child: Text(
                                    category.localizedName(isArabic),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null)
                              setDialogState(() => selectedCategoryId = value);
                          },
                          validator: (value) =>
                              value == null ? requiredMessage : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: selectedBusinessType,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: text(
                              'Business type',
                              '\u0646\u0648\u0639 \u0627\u0644\u0646\u0634\u0627\u0637',
                            ),
                            prefixIcon: const Icon(Icons.storefront_outlined),
                          ),
                          items: [
                            if (!availableBusinessTypes.contains(
                              selectedBusinessType,
                            ))
                              DropdownMenuItem(
                                value: selectedBusinessType,
                                child: Text(selectedBusinessType),
                              ),
                            ...BusinessType.values.map(
                              (type) => DropdownMenuItem(
                                value: type.name,
                                child: Text(
                                  isArabic ? type.titleAr : type.titleEn,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null)
                              setDialogState(
                                () => selectedBusinessType = value,
                              );
                          },
                        ),
                        const SizedBox(height: 12),
                        _responsiveFieldPair(
                          field(
                            priceCtrl,
                            text('Price', '\u0627\u0644\u0633\u0639\u0631'),
                            icon: Icons.payments_outlined,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: (value) {
                              final price = double.tryParse(
                                value?.trim() ?? '',
                              );
                              return price == null || price <= 0
                                  ? invalidPriceMessage
                                  : null;
                            },
                          ),
                          field(
                            oldPriceCtrl,
                            text(
                              'Original price',
                              '\u0627\u0644\u0633\u0639\u0631 \u0642\u0628\u0644 \u0627\u0644\u062e\u0635\u0645',
                            ),
                            icon: Icons.sell_outlined,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: (value) {
                              final oldPrice = value?.trim() ?? '';
                              if (oldPrice.isEmpty) return null;
                              final parsed = double.tryParse(oldPrice);
                              final price = double.tryParse(
                                priceCtrl.text.trim(),
                              );
                              return parsed == null ||
                                      price == null ||
                                      parsed <= price
                                  ? text(
                                      'Must be greater than the sale price',
                                      '\u064a\u062c\u0628 \u0623\u0646 \u064a\u0643\u0648\u0646 \u0623\u0643\u0628\u0631 \u0645\u0646 \u0633\u0639\u0631 \u0627\u0644\u0628\u064a\u0639',
                                    )
                                  : null;
                            },
                          ),
                          breakpoint: 420,
                          spacing: 10,
                        ),
                        const SizedBox(height: 12),
                        _responsiveFieldPair(
                          field(
                            stockCtrl,
                            text(
                              'Stock quantity',
                              '\u0643\u0645\u064a\u0629 \u0627\u0644\u0645\u062e\u0632\u0648\u0646',
                            ),
                            icon: Icons.inventory_2_outlined,
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              final stock = int.tryParse(value?.trim() ?? '');
                              return stock == null || stock < 0
                                  ? invalidStockMessage
                                  : null;
                            },
                          ),
                          field(
                            unitArCtrl,
                            text(
                              'Unit (Arabic)',
                              '\u0648\u062d\u062f\u0629 \u0627\u0644\u0642\u064a\u0627\u0633 \u0628\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
                            ),
                            direction: TextDirection.rtl,
                          ),
                          breakpoint: 420,
                          spacing: 10,
                        ),
                        const SizedBox(height: 12),
                        field(
                          unitEnCtrl,
                          text(
                            'Unit (English)',
                            '\u0648\u062d\u062f\u0629 \u0627\u0644\u0642\u064a\u0627\u0633 \u0628\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629',
                          ),
                          direction: TextDirection.ltr,
                        ),
                        const SizedBox(height: 14),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            text(
                              'Available for purchase',
                              '\u0645\u062a\u0627\u062d \u0644\u0644\u0634\u0631\u0627\u0621',
                            ),
                          ),
                          value: isInStock,
                          onChanged: (value) =>
                              setDialogState(() => isInStock = value),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            text(
                              'Featured product',
                              '\u0645\u0646\u062a\u062c \u0645\u0645\u064a\u0632',
                            ),
                          ),
                          value: isFeatured,
                          onChanged: (value) =>
                              setDialogState(() => isFeatured = value),
                        ),
                        const SizedBox(height: 8),
                        field(
                          specsArCtrl,
                          text(
                            'Specifications (Arabic)',
                            '\u0627\u0644\u0645\u0648\u0627\u0635\u0641\u0627\u062a \u0628\u0627\u0644\u0639\u0631\u0628\u064a\u0629',
                          ),
                          direction: TextDirection.rtl,
                          maxLines: 4,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          text(
                            'Enter one item per line as name: value.',
                            '\u0623\u062f\u062e\u0644 \u0643\u0644 \u0645\u0648\u0627\u0635\u0641\u0629 \u0641\u064a \u0633\u0637\u0631 \u0628\u0635\u064a\u063a\u0629 \u0627\u0644\u0627\u0633\u0645: \u0627\u0644\u0642\u064a\u0645\u0629.',
                          ),
                          style: Theme.of(formContext).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        field(
                          specsEnCtrl,
                          text(
                            'Specifications (English)',
                            '\u0627\u0644\u0645\u0648\u0627\u0635\u0641\u0627\u062a \u0628\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629',
                          ),
                          direction: TextDirection.ltr,
                          maxLines: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(dialogCtx),
                child: Text(loc.translate('cancel')),
              ),
              FilledButton.icon(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false))
                          return;
                        setDialogState(() => isSaving = true);
                        final price = double.parse(priceCtrl.text.trim());
                        final oldPriceText = oldPriceCtrl.text.trim();
                        final updated = product.copyWith(
                          nameAr: nameArCtrl.text.trim(),
                          nameEn: nameEnCtrl.text.trim(),
                          descriptionAr: descriptionArCtrl.text.trim(),
                          descriptionEn: descriptionEnCtrl.text.trim(),
                          price: price,
                          oldPrice: double.tryParse(oldPriceText),
                          clearOldPrice: oldPriceText.isEmpty,
                          categoryId: selectedCategoryId,
                          businessType: selectedBusinessType,
                          images: List<String>.unmodifiable(keptImages),
                          inStock: isInStock,
                          stockCount: int.parse(stockCtrl.text.trim()),
                          unitAr: unitArCtrl.text.trim(),
                          unitEn: unitEnCtrl.text.trim(),
                          specificationsAr: parseSpecifications(
                            specsArCtrl.text,
                          ),
                          specificationsEn: parseSpecifications(
                            specsEnCtrl.text,
                          ),
                          isFeatured: isFeatured,
                        );
                        final success = await productsVM
                            .updateProductInSupabase(
                              updated,
                              newImages: List.unmodifiable(pendingImages),
                            );
                        if (!mounted || !formContext.mounted) return;
                        setDialogState(() => isSaving = false);
                        if (success) {
                          Navigator.pop(dialogCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                text(
                                  'Product updated successfully.',
                                  '\u062a\u0645 \u062a\u062d\u062f\u064a\u062b \u0627\u0644\u0645\u0646\u062a\u062c \u0628\u0646\u062c\u0627\u062d.',
                                ),
                              ),
                              backgroundColor: const Color(0xFF10B981),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                productsVM.errorMessage ??
                                    text(
                                      'Could not update product.',
                                      '\u062a\u0639\u0630\u0631 \u062a\u062d\u062f\u064a\u062b \u0627\u0644\u0645\u0646\u062a\u062c.',
                                    ),
                              ),
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.error,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                icon: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_rounded),
                label: Text(
                  isSaving
                      ? text(
                          'Saving...',
                          '\u062c\u0627\u0631\u064a \u0627\u0644\u062d\u0641\u0638...',
                        )
                      : loc.translate('save_changes'),
                ),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        nameArCtrl.dispose();
        nameEnCtrl.dispose();
        descriptionArCtrl.dispose();
        descriptionEnCtrl.dispose();
        priceCtrl.dispose();
        oldPriceCtrl.dispose();
        stockCtrl.dispose();
        unitArCtrl.dispose();
        unitEnCtrl.dispose();
        specsArCtrl.dispose();
        specsEnCtrl.dispose();
      });
    });
  }

  // DIALOG: CONFIRM DELETE PRODUCT
  // ==========================================
  void _showDeleteConfirmDialog(BuildContext context, ProductModel product) {
    final loc = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: Text(loc.isArabic ? 'تأكيد الحذف' : 'Confirm Delete'),
          content: Text(
            loc.isArabic
                ? 'هل أنت متأكد من رغبتك في حذف المنتج "${product.nameAr}" نهائياً من قاعدة بيانات tempMarket؟'
                : 'Are you sure you want to permanently delete "${product.nameEn}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(loc.translate('cancel')),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final productsVM = Provider.of<ProductsViewModel>(
                  context,
                  listen: false,
                );
                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(dialogCtx).pop();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      loc.isArabic
                          ? '\u062c\u0627\u0631\u064a \u062d\u0630\u0641 \u0627\u0644\u0645\u0646\u062a\u062c...'
                          : 'Deleting product...',
                    ),
                    duration: const Duration(seconds: 30),
                  ),
                );
                final success = await productsVM.deleteProductFromSupabase(
                  product.id,
                );
                if (!mounted) return;
                messenger.hideCurrentSnackBar();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? (loc.isArabic
                                ? '\u062a\u0645 \u062d\u0630\u0641 \u0627\u0644\u0645\u0646\u062a\u062c \u0628\u0646\u062c\u0627\u062d.'
                                : 'Product deleted successfully.')
                          : (loc.isArabic
                                ? '\u062a\u0639\u0630\u0631 \u062d\u0630\u0641 \u0627\u0644\u0645\u0646\u062a\u062c: ${productsVM.errorMessage ?? ''}'
                                : productsVM.errorMessage ??
                                      'Could not delete product.'),
                    ),
                    backgroundColor: success
                        ? const Color(0xFF10B981)
                        : Colors.red,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: Text(loc.isArabic ? 'حذف نهائي' : 'Delete Permanently'),
            ),
          ],
        );
      },
    );
  }

  Widget _reviewMetric(
    String label,
    String value,
    IconData icon,
    ThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withAlpha(130),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String growth,
    required IconData icon,
    required Color color,
    required ThemeData theme,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 112),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withAlpha(25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color.withAlpha(20),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        growth,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 11,
                      color: theme.colorScheme.onSurface.withAlpha(150),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _responsiveCardGrid({
    required int itemCount,
    required Widget Function(BuildContext context, int index) itemBuilder,
    double minCardWidth = 340,
    int maxColumns = 3,
    double spacing = 12,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
    bool shrinkWrap = false,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedPadding = padding.resolve(Directionality.of(context));
        final innerWidth = (constraints.maxWidth - resolvedPadding.horizontal)
            .clamp(0.0, double.infinity);
        final columns = (innerWidth / minCardWidth).floor().clamp(
          1,
          maxColumns,
        );
        final cardWidth = columns == 1
            ? innerWidth
            : (innerWidth - spacing * (columns - 1)) / columns;
        final content = Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < itemCount; i++)
              SizedBox(width: cardWidth, child: itemBuilder(context, i)),
          ],
        );
        if (shrinkWrap) {
          return Padding(padding: padding, child: content);
        }
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          child: content,
        );
      },
    );
  }

  Widget _responsiveFieldPair(
    Widget first,
    Widget second, {
    double breakpoint = 520,
    double spacing = 12,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= breakpoint;
        final width = isWide
            ? (constraints.maxWidth - spacing) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(width: width, child: first),
            SizedBox(width: width, child: second),
          ],
        );
      },
    );
  }
}
