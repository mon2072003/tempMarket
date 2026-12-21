import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../viewmodels/orders_viewmodel.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/location_service.dart';
import '../../data/models/order_model.dart';
import '../../data/models/cart_item_model.dart';
import '../../core/responsive/responsive.dart';

class OrdersHistoryView extends StatefulWidget {
  const OrdersHistoryView({super.key});

  @override
  State<OrdersHistoryView> createState() => _OrdersHistoryViewState();
}

class _OrdersHistoryViewState extends State<OrdersHistoryView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<OrdersViewModel>(context, listen: false).loadOrdersFromSupabase();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context);
    final ordersVM = Provider.of<OrdersViewModel>(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          loc.translate('order_history'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: primary,
          labelColor: primary,
          unselectedLabelColor: theme.colorScheme.onSurface.withAlpha(140),
          tabs: [
            Tab(
              icon: const Icon(Icons.pending_actions_rounded, size: 18),
              text: loc.isArabic ? 'قيد الشراء والتوصيل' : 'In-Progress Purchases',
            ),
            Tab(
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              text: loc.isArabic ? 'تم شراؤها بنجاح' : 'Successfully Purchased',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOrdersList(ordersVM.orders.where((o) => o.status != OrderStatus.delivered).toList(), theme, loc, primary),
          _buildOrdersList(ordersVM.pastDeliveredOrders, theme, loc, primary),
        ],
      ),
    );
  }

  Widget _buildOrdersList(
    List<OrderModel> orders,
    ThemeData theme,
    AppLocalizations loc,
    Color primary,
  ) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.assignment_late_outlined,
                size: 64,
                color: theme.colorScheme.onSurface.withAlpha(100),
              ),
              const SizedBox(height: 16),
              Text(
                loc.translate('no_orders'),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.all(AppResponsive.pagePadding(context)),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 520,
        mainAxisExtent: 380,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
      ),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        final isDelivered = order.status == OrderStatus.delivered;
        final isCompact = MediaQuery.sizeOf(context).width < 380;

        return AppResponsive.centeredContent(
          context: context,
          maxWidth: 720,
          child: Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Order ID and Date
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: primary.withAlpha(20),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.receipt_long_outlined, color: primary, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.id,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${order.date.year}/${order.date.month}/${order.date.day}',
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.colorScheme.onSurface.withAlpha(120),
                              ),
                            ),
                          ],
                        ),
                      ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDelivered
                            ? const Color(0xFF10B981).withAlpha(25)
                            : primary.withAlpha(25),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        order.status.localized(loc.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isDelivered ? const Color(0xFF10B981) : primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(),
                ),

                // Purchased Products Preview
                if (order.items.length <= 1)
                  Column(
                    children: order.items
                        .map(
                          (cartItem) => _buildOrderItemRow(
                            cartItem,
                            loc,
                            theme,
                            primary,
                            isCompact,
                          ),
                        )
                        .toList(),
                  )
                else
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _showOrderItemsDialog(
                      context,
                      order,
                      loc,
                      theme,
                      primary,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withAlpha(70),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant.withAlpha(90),
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildOrderItemRow(
                            order.items.first,
                            loc,
                            theme,
                            primary,
                            isCompact,
                            bottomPadding: 6,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  loc.isArabic
                                      ? '+ ${order.items.length - 1} منتجات أخرى'
                                      : '+ ${order.items.length - 1} more item${order.items.length - 1 == 1 ? '' : 's'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurface
                                        .withAlpha(160),
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _showOrderItemsDialog(
                                  context,
                                  order,
                                  loc,
                                  theme,
                                  primary,
                                ),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  loc.isArabic
                                      ? 'عرض الكل (${order.items.length})'
                                      : 'View all (${order.items.length})',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                const Divider(),
                const SizedBox(height: 6),

                // Order cost details
                _buildCostRow(
                  loc.translate('subtotal'),
                  order.subtotal,
                  loc,
                  theme,
                ),
                const SizedBox(height: 6),
                _buildCostRow(
                  loc.isArabic ? 'ضريبة القيمة المضافة (VAT)' : 'VAT / Tax',
                  order.tax,
                  loc,
                  theme,
                ),
                const SizedBox(height: 6),
                _buildCostRow(
                  loc.translate('delivery_fee'),
                  order.deliveryFee,
                  loc,
                  theme,
                ),
                if (order.discount > 0) ...[
                  const SizedBox(height: 6),
                  _buildCostRow(
                    loc.translate('discount'),
                    -order.discount,
                    loc,
                    theme,
                    color: const Color(0xFF10B981),
                  ),
                ],
                const Divider(height: 20),

                // Total and Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.translate('total'),
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface.withAlpha(120),
                          ),
                        ),
                        Text(
                          '${order.total.toStringAsFixed(2)} ${loc.translate('sar')}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        if (!isDelivered) ...[
                          IconButton(
                            tooltip: loc.isArabic ? 'فتح المسار في خرائط جوجل' : 'Open in Google Maps',
                            icon: const Icon(Icons.map_outlined, color: Colors.blue, size: 20),
                            onPressed: () async {
                              final uri = Uri.parse(LocationService.getNavigationUrl(
                                destLat: LocationService.defaultLat + 0.02,
                                destLng: LocationService.defaultLng + 0.02,
                              ));
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              }
                            },
                          ),
                          const SizedBox(width: 4),
                        ]
                        else
                          OutlinedButton.icon(
                            onPressed: () {
                              final cartVM = Provider.of<CartViewModel>(context, listen: false);
                              for (var itm in order.items) {
                                cartVM.addToCart(itm.product, quantity: itm.quantity);
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    loc.isArabic ? 'تمت إضافة المنتجات إلى السلة مجدداً' : 'Items added to cart again',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.replay_rounded, size: 16),
                            label: Text(
                              loc.isArabic ? 'إعادة الشراء' : 'Reorder',
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          ),
        );
      },
    );
  }

  Widget _buildOrderItemRow(
    CartItemModel cartItem,
    AppLocalizations loc,
    ThemeData theme,
    Color primary,
    bool isCompact, {
    double bottomPadding = 10,
  }) {
    final imageUrl = cartItem.product.images.isNotEmpty
        ? cartItem.product.images.first
        : '';
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: isCompact ? 40 : 48,
              height: isCompact ? 40 : 48,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: primary.withAlpha(20),
                  child: Icon(
                    Icons.inventory_2_outlined,
                    color: primary,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: isCompact ? 8 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cartItem.product.localizedName(loc.isArabic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${cartItem.quantity}x ${cartItem.product.price.toStringAsFixed(0)} ${loc.translate('sar')}',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withAlpha(140),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              '${cartItem.totalPrice.toStringAsFixed(0)} ${loc.translate('sar')}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showOrderItemsDialog(
    BuildContext context,
    OrderModel order,
    AppLocalizations loc,
    ThemeData theme,
    Color primary,
  ) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.shopping_bag_outlined, color: primary, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                loc.isArabic
                    ? 'محتويات الطلب ${order.id}'
                    : 'Order ${order.id} Items',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 420),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < order.items.length; i++) ...[
                  _buildOrderItemRow(
                    order.items[i],
                    loc,
                    theme,
                    primary,
                    false,
                    bottomPadding: 0,
                  ),
                  if (i < order.items.length - 1) const Divider(height: 16),
                ],
                const Divider(height: 24),
                _buildCostRow(
                  loc.translate('subtotal'),
                  order.subtotal,
                  loc,
                  theme,
                ),
                const SizedBox(height: 6),
                _buildCostRow(
                  loc.isArabic ? 'ضريبة القيمة المضافة (VAT)' : 'VAT / Tax',
                  order.tax,
                  loc,
                  theme,
                ),
                const SizedBox(height: 6),
                _buildCostRow(
                  loc.translate('delivery_fee'),
                  order.deliveryFee,
                  loc,
                  theme,
                ),
                if (order.discount > 0) ...[
                  const SizedBox(height: 6),
                  _buildCostRow(
                    loc.translate('discount'),
                    -order.discount,
                    loc,
                    theme,
                    color: const Color(0xFF10B981),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      loc.translate('total'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${order.total.toStringAsFixed(2)} ${loc.translate('sar')}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(loc.isArabic ? 'إغلاق' : 'Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildCostRow(
    String label,
    double amount,
    AppLocalizations loc,
    ThemeData theme, {
    Color? color,
  }) {
    final valueColor = color ?? theme.colorScheme.onSurface.withAlpha(170);
    final prefix = amount < 0 ? '- ' : '';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: valueColor),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$prefix${amount.abs().toStringAsFixed(2)} ${loc.translate('sar')}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
