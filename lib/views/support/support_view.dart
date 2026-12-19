import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../core/services/supabase_service.dart';
import '../../core/localization/app_localizations.dart';
import '../widgets/custom_button.dart';

class SupportView extends StatefulWidget {
  const SupportView({super.key});

  @override
  State<SupportView> createState() => _SupportViewState();
}

class _SupportViewState extends State<SupportView> {
  final _messageController = TextEditingController();
  final _nameController = TextEditingController();
  String _selectedTopic = 'order_inquiry';
  bool _isSubmitting = false;
  bool _isLoadingTickets = true;
  List<Map<String, dynamic>> _myTickets = [];
  String? _loadedUserId = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = Provider.of<AuthViewModel>(context).currentUser?.id;
    if (userId == _loadedUserId) return;
    _loadedUserId = userId;
    if (userId == null) {
      setState(() {
        _myTickets = [];
        _isLoadingTickets = false;
      });
    } else {
      setState(() => _isLoadingTickets = true);
      _loadMySupportTickets();
    }
  }

  Future<void> _loadMySupportTickets() async {
    final tickets = await SupabaseService().getMySupportTickets();
    if (!mounted) return;
    setState(() {
      _myTickets = tickets;
      _isLoadingTickets = false;
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context);
    final themeVM = Provider.of<ThemeViewModel>(context);
    final brand = themeVM.currentBrand;
    final primary = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          loc.translate('support'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: loc.isArabic
                ? '\u062A\u062D\u062F\u064A\u062B'
                : 'Refresh requests',
            onPressed: _loadMySupportTickets,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primary, brand.secondaryColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(40),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      size: 36,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.translate('contact_us'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          loc.translate('support_desc'),
                          style: TextStyle(
                            color: Colors.white.withAlpha(220),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick Contact Options (Hotline, WhatsApp, Email)
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = constraints.maxWidth < 560
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _buildContactActionCard(
                    title: loc.translate('hotline'),
                    subtitle: brand.hotline,
                    icon: Icons.phone_in_talk_rounded,
                    color: const Color(0xFF3B82F6),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${loc.isArabic ? "جاري الاتصال بالرقم" : "Calling"} ${brand.hotline}',
                          ),
                        ),
                      );
                    },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildContactActionCard(
                    title: loc.translate('whatsapp'),
                    subtitle: brand.whatsappNumber,
                    icon: Icons.chat_rounded,
                    color: const Color(0xFF10B981),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${loc.isArabic ? "فتح محادثة واتساب مع" : "Opening WhatsApp with"} ${brand.whatsappNumber}',
                          ),
                        ),
                      );
                    },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),

            Card(
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.email_outlined, color: primary),
                ),
                title: Text(
                  loc.isArabic
                      ? 'البريد الإلكتروني الرسمي'
                      : 'Official Support Email',
                ),
                subtitle: Text(brand.email),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Email: ${brand.email}')),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            Card(
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.location_on_outlined, color: primary),
                ),
                title: Text(
                  loc.isArabic
                      ? 'المقر الرئيسي والفروع'
                      : 'Headquarters & Locations',
                ),
                subtitle: Text(
                  loc.isArabic ? brand.addressAr : brand.addressEn,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Submit Ticket / Inquiry Form
            Text(
              loc.translate('send_ticket'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedTopic,
                      decoration: InputDecoration(
                        labelText: loc.isArabic
                            ? 'نوع الاستفسار'
                            : 'Inquiry Type',
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'order_inquiry',
                          child: Text(
                            loc.isArabic
                                ? 'استفسار عن طلب سابق'
                                : 'Order Inquiry',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'product_inquiry',
                          child: Text(
                            loc.isArabic
                                ? 'استفسار عن مواصفات منتج'
                                : 'Product Specs',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'delivery_inquiry',
                          child: Text(
                            loc.isArabic
                                ? 'توصيل وتوريدات خاصة'
                                : 'Delivery & Supplies',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'feedback',
                          child: Text(
                            loc.isArabic
                                ? 'شكوى أو مقترح'
                                : 'Feedback / Complaint',
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedTopic = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: loc.translate('name'),
                        hintText: loc.isArabic
                            ? 'الاسم الكامل أو اسم الشركة'
                            : 'Full Name or Company',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _messageController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: loc.translate('message_hint'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    CustomButton(
                      text: loc.translate('send'),
                      icon: Icons.send_rounded,
                      isLoading: _isSubmitting,
                      onPressed: () async {
                        if (_messageController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                loc.isArabic
                                    ? '\u064A\u0631\u062C\u0649 \u0643\u062A\u0627\u0628\u0629 \u0646\u0635 \u0627\u0644\u0631\u0633\u0627\u0644\u0629 \u0623\u0648\u0644\u0627\u064B'
                                    : 'Please enter your message.',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        final currentUser = Provider.of<AuthViewModel>(
                          context,
                          listen: false,
                        ).currentUser;
                        if (currentUser == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                loc.isArabic
                                    ? '\u064A\u0631\u062C\u0649 \u062A\u0633\u062C\u064A\u0644 \u0627\u0644\u062F\u062E\u0648\u0644 \u0644\u0625\u0631\u0633\u0627\u0644 \u0631\u0633\u0627\u0644\u0629 \u0644\u0644\u062F\u0639\u0645'
                                    : 'Sign in to send a support request and view replies.',
                                style: const TextStyle(color: Colors.white),
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        final messenger = ScaffoldMessenger.of(context);
                        setState(() => _isSubmitting = true);
                        final userName = _nameController.text.trim().isNotEmpty
                            ? _nameController.text.trim()
                            : currentUser.name;
                        final saved = await SupabaseService()
                            .insertSupportTicket(
                              name: userName,
                              email: currentUser.email,
                              subject: _selectedTopic,
                              message: _messageController.text.trim(),
                            );

                        if (!mounted) return;
                        setState(() {
                          _isSubmitting = false;
                          if (saved) _messageController.clear();
                        });
                        if (saved) await _loadMySupportTickets();
                        if (!mounted) return;

                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              saved
                                  ? (loc.isArabic
                                        ? '\u062A\u0645 \u0625\u0631\u0633\u0627\u0644 \u0631\u0633\u0627\u0644\u062A\u0643 \u0644\u0644\u062F\u0639\u0645'
                                        : 'Support request sent successfully.')
                                  : (loc.isArabic
                                        ? '\u062A\u0639\u0630\u0631 \u0625\u0631\u0633\u0627\u0644 \u0631\u0633\u0627\u0644\u062A\u0643. \u062D\u0627\u0648\u0644 \u0645\u0631\u0629 \u0623\u062E\u0631\u0649.'
                                        : 'Could not send your request. Please try again.'),
                              style: const TextStyle(color: Colors.white),
                            ),
                            backgroundColor: saved
                                ? const Color(0xFF10B981)
                                : Colors.red,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildMyTickets(theme, loc),
          const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMyTickets(ThemeData theme, AppLocalizations loc) {
    final primary = theme.colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          loc.isArabic
              ? '\u0637\u0644\u0628\u0627\u062A\u064A \u0644\u0644\u062F\u0639\u0645'
              : 'My support requests',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (_isLoadingTickets)
          const Center(child: CircularProgressIndicator())
        else if (_myTickets.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                loc.isArabic
                    ? '\u0644\u0627 \u062A\u0648\u062C\u062F \u0637\u0644\u0628\u0627\u062A \u062F\u0639\u0645 \u062D\u062A\u0649 \u0627\u0644\u0622\u0646.'
                    : 'You have not sent any support requests yet.',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          )
        else
          for (final ticket in _myTickets)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _topicLabel(
                              ticket['subject']?.toString() ?? '',
                              loc.isArabic,
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            (ticket['admin_reply']?.toString() ?? '').isEmpty
                                ? (loc.isArabic
                                      ? '\u0642\u064A\u062F \u0627\u0644\u0645\u0631\u0627\u062C\u0639\u0629'
                                      : 'Open')
                                : (loc.isArabic
                                      ? '\u062A\u0645 \u0627\u0644\u0631\u062F'
                                      : 'Replied'),
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(ticket['message']?.toString() ?? ''),
                    if ((ticket['admin_reply']?.toString() ?? '')
                        .isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: primary.withAlpha(12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loc.isArabic
                                  ? '\u0631\u062F \u0641\u0631\u064A\u0642 \u0627\u0644\u062F\u0639\u0645'
                                  : 'Support team reply',
                              style: TextStyle(
                                color: primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(ticket['admin_reply'].toString()),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
      ],
    );
  }

  String _topicLabel(String topic, bool isArabic) {
    return switch (topic) {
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
      _ => topic,
    };
  }

  Widget _buildContactActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurface.withAlpha(140),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
