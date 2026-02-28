import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../services/auth_service.dart';
import '../../../models/child_model.dart';
import '../../../services/child_service.dart';
import '../../children/screens/add_child_screen.dart';
import '../../admin/screens/search_user_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? _userData;
  final _authService = AuthService();
  final _childService = ChildService();
  List<ChildModel> _children = [];
  bool _loadingChildren = false;
  StreamSubscription<List<ChildModel>>? _childrenSub;

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  void _showProfileDialog() {
    if (_userData == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'بيانات الملف الشخصي',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF333333),
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildProfileField('الاسم الكامل', _userData!['fullName'] ?? 'غير محدد'),
              _buildProfileField('البريد الإلكتروني', _userData!['email'] ?? 'غير محدد'),
              _buildProfileField('رقم الهاتف', _userData!['phone'] ?? 'غير محدد'),
              _buildProfileField('الدور', _userData!['role'] ?? 'غير محدد'),
            ],
          ),
        ),
        actions: [
          Center(
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A90A4),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: const Text('إغلاق'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF666666),
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              border: Border.all(color: const Color(0xFFDDDDDD)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF333333),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingAction() {
    if (_userData == null) return const SizedBox.shrink();

    if (_userData!['role'] == 'center') {
      // center does not add children
      return FloatingActionButton(
        onPressed: () {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const SearchUserScreen()));
        },
        tooltip: 'البحث عن مستخدم',
        backgroundColor: const Color(0xFF4A90A4),
        child: const Icon(Icons.search),
      );
    }

    if (_userData!['role'] == 'admin') {
      // admin can search but also maybe add own children
      return FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const SearchUserScreen()));
        },
        label: const Text('بحث مستخدم'),
        icon: const Icon(Icons.search),
        backgroundColor: const Color(0xFF4A90A4),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildChildCard(ChildModel child) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: child.approved ? const Color(0xFFF0F8F5) : Colors.white,
        border: Border.all(
          color: child.approved ? const Color(0xFFB8E6D5) : const Color(0xFFDDDDDD),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: const Color(0xFFDDDDDD)),
            ),
            child: Center(
              child: Icon(
                child.gender == 'male' ? Icons.boy : Icons.girl,
                color: const Color(0xFF4A90A4),
                size: 28,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.childName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'مواليد: ${child.birthDate}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF666666),
                  ),
                ),
              ],
            ),
          ),
          if (child.approved)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFFC8E6C9)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 16),
                  SizedBox(width: 6),
                  Text(
                    'موافق عليه',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الصفحة الرئيسية'),
        centerTitle: true,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: Tooltip(
                  message: 'عرض الملف الشخصي',
                  child: GestureDetector(
                    onTap: _showProfileDialog,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F0F0),
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                          color: const Color(0xFFDDDDDD),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.person,
                        color: const Color(0xFF4A90A4),
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              onPressed: _signOut,
              icon: const Icon(Icons.logout),
              tooltip: 'تسجيل الخروج',
            ),
          ),
        ],
      ),
      body: _userData == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome section
                  Text(
                    'مرحباً بك',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF333333),
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _userData!['fullName'] ?? currentUser?.email ?? 'مستخدم',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: const Color(0xFF4A90A4),
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  const SizedBox(height: 32),

                  // User information card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      border: Border.all(color: const Color(0xFFDDDDDD)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'معلومات الحساب',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF333333),
                              ),
                        ),
                        const SizedBox(height: 16),
                        _buildInfoRow('البريد الإلكتروني:', _userData!['email'] ?? 'غير محدد'),
                        const SizedBox(height: 12),
                        _buildInfoRow('رقم الهاتف:', _userData!['phone'] ?? 'غير محدد'),
                        const SizedBox(height: 12),
                        _buildInfoRow('الدور:', _userData!['role'] ?? 'غير محدد'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // children section for parents and admins
                  if (_userData != null && _userData!['role'] != 'center') ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'أطفالي',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF333333),
                              ),
                        ),
                        if (_userData!['role'] == 'user')
                          InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AddChildScreen(parentId: currentUser!.uid),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4A90A4),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.add, color: Colors.white, size: 18),
                                  SizedBox(width: 4),
                                  Text(
                                    'إضافة',
                                    style: TextStyle(color: Colors.white, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_loadingChildren)
                      const Center(child: CircularProgressIndicator())
                    else if (_children.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                          border: Border.all(color: const Color(0xFFDDDDDD)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.child_care,
                                size: 48,
                                color: const Color(0xFFCCCCCC),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'لا يوجد أطفال مضافين بعد',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: const Color(0xFF999999),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Column(
                        children: _children
                            .map((c) => _buildChildCard(c))
                            .toList(),
                      ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
      floatingActionButton: _buildFloatingAction(),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF666666),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF333333),
              height: 1.4,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    final data = await _authService.fetchUserByUid(uid);
    if (mounted) {
      setState(() => _userData = data);
      // after obtaining role, load children if appropriate
      if (data != null && data['role'] != 'center') {
        _subscribeChildren();
      }
    }
  }

    void _subscribeChildren() {
    String? uid;
    final dynamic maybeUid = (_userData ?? <String, dynamic>{})['uid'];
    if (maybeUid != null) {
      uid = maybeUid.toString().trim();
    } else {
      uid = currentUser?.uid?.trim();
    }
    if (uid == null) return;
    // cancel existing
    _childrenSub?.cancel();
    setState(() => _loadingChildren = true);
    _childrenSub = _childService.childrenForParent(uid).listen((list) {
      if (mounted) {
        setState(() {
          _children = list;
          _loadingChildren = false;
        });
      }
    }, onError: (_) {
      if (mounted) setState(() => _loadingChildren = false);
    });
  }

  @override
  void dispose() {
    _childrenSub?.cancel();
    super.dispose();
  }
}