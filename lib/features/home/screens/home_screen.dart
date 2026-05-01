import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../models/child_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/child_service.dart';
import '../../../utils/app_ui.dart';
import '../../admin/screens/search_user_screen.dart';
import '../../admin/screens/vaccine_management_screen.dart';
import '../../center/screens/center_appointments_screen.dart';
import '../../children/screens/add_child_screen.dart';
import '../../children/screens/child_vaccination_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  final _authService = AuthService();
  final _childService = ChildService();
  final _firestore = FirebaseFirestore.instance;

  Map<String, dynamic>? _userData;
  bool _loadingUserData = true;
  String? _userDataError;
  List<ChildModel> _children = [];
  bool _loadingChildren = false;
  String? _childrenError;
  StreamSubscription<List<ChildModel>>? _childrenSub;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _childrenSub?.cancel();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final uid = currentUser?.uid;
    if (uid == null) {
      if (!mounted) return;
      setState(() {
        _loadingUserData = false;
        _userDataError = 'لا يوجد مستخدم مسجل دخول حاليًا.';
      });
      return;
    }

    setState(() {
      _loadingUserData = true;
      _userDataError = null;
    });

    try {
      final data = await _authService.fetchUserByUid(uid);
      if (!mounted) return;

      final role = (data?['role'] ?? '').toString().trim();
      setState(() {
        _userData = data;
        _loadingUserData = false;
        _userDataError = data == null
            ? 'تم تسجيل الدخول لكن لم يتم العثور على مستند المستخدم داخل مجموعة users.'
            : null;
      });

      if (role == 'user') {
        _subscribeChildren(uid);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingUserData = false;
        _userDataError = error.toString();
      });
    }
  }

  void _subscribeChildren(String uid) {
    _childrenSub?.cancel();
    setState(() {
      _loadingChildren = true;
      _childrenError = null;
    });

    _childrenSub = _childService.childrenForParent(uid).listen((list) {
      if (!mounted) return;
      setState(() {
        _children = list;
        _loadingChildren = false;
        _childrenError = null;
      });
    }, onError: (error) {
      if (!mounted) return;
      setState(() {
        _loadingChildren = false;
        _childrenError = error.toString();
      });
    });
  }

  bool _isManagementRole(String role) {
    final normalized = role.trim();
    return normalized == 'counter' || normalized == 'center';
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  String _roleLabel(String role) {
    return _isManagementRole(role) ? 'المركز الصحي' : 'ولي الأمر';
  }

  String _firstName(String fullName) {
    final value = fullName.trim();
    if (value.isEmpty) return 'المستخدم';
    return value.split(' ').first;
  }

  double _tileWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final itemWidth = (width - 52) / 2;
    return itemWidth < 160 ? 160 : itemWidth;
  }

  void _showProfileDialog() {
    if (_userData == null) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('الملف الشخصي'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _profileRow('الاسم', (_userData!['fullName'] ?? '-').toString()),
            _profileRow('البريد', (_userData!['email'] ?? '-').toString()),
            _profileRow('الهاتف', (_userData!['phone'] ?? '-').toString()),
            _profileRow('الدور', _roleLabel((_userData!['role'] ?? '').toString())),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  Widget _profileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroCard(String role) {
    final management = _isManagementRole(role);
    final name = _firstName((_userData?['fullName'] ?? '').toString());
    return AppCard(
      color: AppColors.surfaceAlt,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoBadge(
                  label: _roleLabel(role),
                  color: management ? AppColors.success : AppColors.primary,
                  background: management ? AppColors.successSoft : AppColors.primarySoft,
                ),
                const SizedBox(height: 14),
                Text(
                  'مرحبًا، $name',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  management
                      ? 'تابع الطلبات والجرعات وإدارة الأطفال من لوحة تحكم مرتبطة ببيانات Firebase الحية.'
                      : 'استعرض أطفالك، اختر الجرعات المناسبة، وتابع حالة السجل والتطعيمات من حسابك مباشرة.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 92,
            child: Column(
              children: [
                SoftIconBadge(
                  icon: management
                      ? Icons.local_hospital_outlined
                      : Icons.family_restroom_outlined,
                  color: management ? AppColors.success : AppColors.primary,
                  background:
                      management ? AppColors.successSoft : AppColors.primarySoft,
                  size: 28,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _showProfileDialog,
                    child: const Text('الحساب'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SoftIconBadge(
            icon: icon,
            color: color,
            background: color.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickAction({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppThemeTokens.cardRadius),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SoftIconBadge(
              icon: icon,
              color: color,
              background: color.withValues(alpha: 0.12),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _childAddTile() {
    return InkWell(
      onTap: () async {
        if (currentUser == null) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AddChildScreen(parentId: currentUser!.uid),
          ),
        );
        if (!mounted || currentUser == null) return;
        _subscribeChildren(currentUser!.uid);
      },
      borderRadius: BorderRadius.circular(AppThemeTokens.cardRadius),
      child: SizedBox(
        width: 180,
        child: AppCard(
          color: AppColors.surfaceAlt,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              SoftIconBadge(
                icon: Icons.add_rounded,
                color: AppColors.primary,
                background: AppColors.primarySoft,
                size: 28,
              ),
              Spacer(),
              Text(
                'إضافة طفل',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'إضافة ملف جديد وربطه بسجل التطعيمات.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _childTile(ChildModel child) {
    final birthDate = DateTime.tryParse(child.birthDate);
    final ageInMonths = birthDate == null
        ? 0
        : DateTime.now().difference(birthDate).inDays ~/ 30;
    final accent = ageAccent(ageInMonths);

    return InkWell(
      onTap: () {
        if (currentUser == null) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChildVaccinationScreen(
              child: child,
              parentId: currentUser!.uid,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(AppThemeTokens.cardRadius),
      child: SizedBox(
        width: 230,
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SoftIconBadge(
                    icon: child.gender == 'male'
                        ? Icons.boy_outlined
                        : Icons.girl_outlined,
                    color: accent,
                    background: accent.withValues(alpha: 0.12),
                    size: 28,
                  ),
                  const Spacer(),
                  StatusChip(
                    label: child.approved ? 'مفعل' : 'بانتظار المراجعة',
                    color: child.approved ? AppColors.success : AppColors.warning,
                    background: child.approved
                        ? AppColors.successSoft
                        : AppColors.warningSoft,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                child.childName,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'تاريخ الميلاد: ${child.birthDate}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'العمر التقريبي: ${ageInMonths >= 12 ? '${ageInMonths ~/ 12} سنة' : '$ageInMonths شهر'}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _parentDashboard(String role) {
    final uid = currentUser?.uid ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heroCard(role),
        AppThemeTokens.sectionGap,
        const SectionTitle(
          title: 'أطفالك',
          subtitle: 'اختر الطفل لعرض الجرعات المتاحة وسجل التطعيمات.',
        ),
        const SizedBox(height: 12),
        if (_loadingChildren)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_childrenError != null)
          EmptyStateCard(
            icon: Icons.error_outline,
            title: 'تعذر تحميل الأطفال',
            subtitle: _childrenError!,
            action: OutlinedButton.icon(
              onPressed: uid.isEmpty ? null : () => _subscribeChildren(uid),
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          )
        else
          SizedBox(
            height: 220,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _children.length + 1,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                if (index == 0) return _childAddTile();
                return _childTile(_children[index - 1]);
              },
            ),
          ),
        AppThemeTokens.sectionGap,
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore.collection('appointments').where('parentId', isEqualTo: uid).snapshots(),
          builder: (context, appointmentsSnapshot) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore.collection('vaccination_records').where('parentId', isEqualTo: uid).snapshots(),
              builder: (context, recordsSnapshot) {
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _firestore.collection('vaccines').snapshots(),
                  builder: (context, vaccinesSnapshot) {
                    final appointments = appointmentsSnapshot.data?.docs ?? [];
                    final records = recordsSnapshot.data?.docs ?? [];
                    final vaccines = vaccinesSnapshot.data?.docs ?? [];

                    final pendingCount = appointments.where((doc) {
                      return (doc.data()['status'] ?? '').toString().trim() == 'pending';
                    }).length;
                    final completedCount = records.where((doc) {
                      return (doc.data()['status'] ?? '').toString().trim() == 'completed';
                    }).length;

                    return Column(
                      children: [
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: _tileWidth(context),
                              child: _metricTile(
                                title: 'الأطفال',
                                value: _children.length.toString(),
                                subtitle: 'ملفات مرتبطة بحسابك',
                                icon: Icons.child_care_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                            SizedBox(
                              width: _tileWidth(context),
                              child: _metricTile(
                                title: 'طلبات قيد الانتظار',
                                value: pendingCount.toString(),
                                subtitle: 'بانتظار اعتماد المركز',
                                icon: Icons.schedule_outlined,
                                color: AppColors.warning,
                              ),
                            ),
                            SizedBox(
                              width: _tileWidth(context),
                              child: _metricTile(
                                title: 'جرعات مكتملة',
                                value: completedCount.toString(),
                                subtitle: 'جرعات معتمدة',
                                icon: Icons.verified_outlined,
                                color: AppColors.success,
                              ),
                            ),
                            SizedBox(
                              width: _tileWidth(context),
                              child: _metricTile(
                                title: 'اللقاحات العامة',
                                value: vaccines.length.toString(),
                                subtitle: 'متاحة حسب العمر',
                                icon: Icons.vaccines_outlined,
                                color: AppColors.purple,
                              ),
                            ),
                          ],
                        ),
                        AppThemeTokens.sectionGap,
                        const HighlightBanner(
                          icon: Icons.info_outline,
                          title: 'متابعة السجل',
                          subtitle:
                              'اضغط على أي طفل لعرض الجرعات المناسبة لعمره ثم أرسل الطلب ليظهر في السجل مباشرة.',
                          color: AppColors.primary,
                          background: AppColors.surfaceAlt,
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _managementDashboard(String role) {
    final uid = currentUser?.uid ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heroCard(role),
        AppThemeTokens.sectionGap,
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _firestore.collection('children').snapshots(),
          builder: (context, childrenSnapshot) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestore.collection('appointments').snapshots(),
              builder: (context, appointmentsSnapshot) {
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _firestore.collection('vaccination_records').snapshots(),
                  builder: (context, recordsSnapshot) {
                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _firestore.collection('vaccines').snapshots(),
                      builder: (context, vaccinesSnapshot) {
                        final childrenCount = childrenSnapshot.data?.docs.length ?? 0;
                        final appointments = appointmentsSnapshot.data?.docs ?? [];
                        final records = recordsSnapshot.data?.docs ?? [];
                        final vaccinesCount = vaccinesSnapshot.data?.docs.length ?? 0;

                        final pendingCount = appointments.where((doc) {
                          return (doc.data()['status'] ?? '').toString().trim() == 'pending';
                        }).length;
                        final completedCount = records.where((doc) {
                          return (doc.data()['status'] ?? '').toString().trim() == 'completed';
                        }).length;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                SizedBox(
                                  width: _tileWidth(context),
                                  child: _metricTile(
                                    title: 'الأطفال',
                                    value: childrenCount.toString(),
                                    subtitle: 'ملفات في النظام',
                                    icon: Icons.groups_2_outlined,
                                    color: AppColors.primary,
                                  ),
                                ),
                                SizedBox(
                                  width: _tileWidth(context),
                                  child: _metricTile(
                                    title: 'طلبات معلقة',
                                    value: pendingCount.toString(),
                                    subtitle: 'بانتظار الاعتماد',
                                    icon: Icons.pending_actions_outlined,
                                    color: AppColors.warning,
                                  ),
                                ),
                                SizedBox(
                                  width: _tileWidth(context),
                                  child: _metricTile(
                                    title: 'جرعات معتمدة',
                                    value: completedCount.toString(),
                                    subtitle: 'سجلات مكتملة',
                                    icon: Icons.verified_outlined,
                                    color: AppColors.success,
                                  ),
                                ),
                                SizedBox(
                                  width: _tileWidth(context),
                                  child: _metricTile(
                                    title: 'لقاحات عامة',
                                    value: vaccinesCount.toString(),
                                    subtitle: 'متاحة للجميع',
                                    icon: Icons.vaccines_outlined,
                                    color: AppColors.purple,
                                  ),
                                ),
                              ],
                            ),
                            AppThemeTokens.sectionGap,
                            const SectionTitle(
                              title: 'إجراءات سريعة',
                              subtitle: 'كل بطاقة تنقلك مباشرة إلى ميزة مرتبطة ببيانات Firebase الحقيقية.',
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                SizedBox(
                                  width: _tileWidth(context),
                                  child: _quickAction(
                                    title: 'إدارة التطعيمات',
                                    subtitle: 'إضافة أو تعديل الجرعات العامة التي تظهر في سجلات الأطفال.',
                                    icon: Icons.vaccines_outlined,
                                    color: AppColors.primary,
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const VaccineManagementScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: _tileWidth(context),
                                  child: _quickAction(
                                    title: 'اعتماد الجرعات',
                                    subtitle: 'مراجعة الطلبات وتحويلها إلى جرعات مكتملة تحت المركز.',
                                    icon: Icons.fact_check_outlined,
                                    color: AppColors.success,
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => CenterAppointmentsScreen(
                                            currentUserId: uid,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: _tileWidth(context),
                                  child: _quickAction(
                                    title: 'إدارة الأطفال',
                                    subtitle: 'البحث عن المستخدمين وتعديل الأطفال وحذف السجلات عند الحاجة.',
                                    icon: Icons.manage_accounts_outlined,
                                    color: AppColors.warning,
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const SearchUserScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: _tileWidth(context),
                                  child: _quickAction(
                                    title: 'الملف الشخصي',
                                    subtitle: 'عرض بيانات الحساب الحالي والتحقق من الدور والمعلومات.',
                                    icon: Icons.person_outline,
                                    color: AppColors.purple,
                                    onTap: _showProfileDialog,
                                  ),
                                ),
                              ],
                            ),
                            AppThemeTokens.sectionGap,
                            OutlinedButton.icon(
                              onPressed: _signOut,
                              icon: const Icon(Icons.logout_outlined),
                              label: const Text('تسجيل الخروج'),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = (_userData?['role'] ?? '').toString().trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('اللقاحات'),
        actions: [
          IconButton(
            tooltip: 'الملف الشخصي',
            onPressed: _showProfileDialog,
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: _loadingUserData
          ? const Center(child: CircularProgressIndicator())
          : _userDataError != null
          ? Padding(
              padding: AppThemeTokens.pagePadding,
              child: EmptyStateCard(
                icon: Icons.person_search_outlined,
                title: 'تعذر فتح الصفحة الرئيسية',
                subtitle: _userDataError!,
                action: OutlinedButton.icon(
                  onPressed: _loadUserData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة المحاولة'),
                ),
              ),
            )
          : _userData == null
          ? Padding(
              padding: AppThemeTokens.pagePadding,
              child: EmptyStateCard(
                icon: Icons.person_off_outlined,
                title: 'بيانات الحساب غير مكتملة',
                subtitle: 'تم تسجيل الدخول لكن لم يتم العثور على مستند المستخدم داخل مجموعة users.',
                action: OutlinedButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout_outlined),
                  label: const Text('تسجيل الخروج'),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                await _loadUserData();
                if (role == 'user' && currentUser != null) {
                  _subscribeChildren(currentUser!.uid);
                }
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppThemeTokens.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (role == 'user') _parentDashboard(role),
                    if (_isManagementRole(role)) _managementDashboard(role),
                    if (role.isNotEmpty && role != 'user' && !_isManagementRole(role))
                      const EmptyStateCard(
                        icon: Icons.policy_outlined,
                        title: 'الدور غير مدعوم',
                        subtitle: 'قيمة role الحالية لا تطابق user أو counter أو center.',
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
