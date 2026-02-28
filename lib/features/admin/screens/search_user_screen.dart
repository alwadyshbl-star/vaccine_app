import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import '../../../services/auth_service.dart';
import '../../../models/child_model.dart';
import '../../../services/child_service.dart';

class SearchUserScreen extends StatefulWidget {
  const SearchUserScreen({super.key});

  @override
  State<SearchUserScreen> createState() => _SearchUserScreenState();
}

class _SearchUserScreenState extends State<SearchUserScreen> {
  final _queryController = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = false;
  String? _error;

  Future<void> _search() async {
    final q = _queryController.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _isLoading = true;
      _error = null;
      _results = [];
    });
    try {
      _results = await AuthService().searchUsers(q);
      if (_results.isEmpty) {
        _error = 'لم يتم العثور على مستخدم';
      }
    } catch (e) {
      _error = 'حدث خطأ أثناء البحث';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openChildren(Map<String, dynamic> user) {
    final uid = (user['uid'] ?? '').toString().trim();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => UserChildrenScreen(userUid: uid, userName: user['fullName'] ?? ''),
    ));
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('بحث عن مستخدم'),
        centerTitle: true,
        elevation: 0,
        actions: [
          if (kDebugMode)
            IconButton(
              tooltip: 'تنظيف parentId (مرة واحدة)',
              icon: const Icon(Icons.cleaning_services_outlined),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('تنظيف بيانات الأطفال'),
                    content: const Text('سيتم تقليم الحقول parentId في جميع مستندات children. تنفيذ الآن؟'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
                      TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('نفّذ')),
                    ],
                  ),
                );

                if (confirm == true) {
                  final count = await ChildService().trimAllParentIds();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تحديث $count مستند(ات)')));
                  }
                }
              },
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'البحث عن مستخدم',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF333333),
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'أدخل البريد الإلكتروني أو الاسم',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF666666),
                  ),
            ),
            const SizedBox(height: 20),
            
            // Search field with button
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _queryController,
                    decoration: const InputDecoration(
                      labelText: 'بريد أو اسم',
                      hintText: 'example@email.com',
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF4A90A4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconButton(
                    onPressed: _search,
                    icon: const Icon(Icons.search, color: Colors.white),
                    tooltip: 'بحث',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Results
            if (_isLoading)
              const Expanded(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Expanded(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline, color: Colors.red, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (_results.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 48,
                        color: const Color(0xFFCCCCCC),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'ابدأ البحث عن مستخدم',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF999999),
                            ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: _results.length,
                  itemBuilder: (_, idx) {
                    final user = _results[idx];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFDDDDDD)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: Container(
                          width: 45,
                          height: 45,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(50),
                            border: Border.all(color: const Color(0xFFDDDDDD)),
                          ),
                          child: const Center(
                            child: Icon(Icons.person, color: Color(0xFF4A90A4), size: 24),
                          ),
                        ),
                        title: Text(
                          user['fullName'] ?? 'غير معروف',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF333333),
                          ),
                        ),
                        subtitle: Text(
                          user['email'] ?? '',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF666666),
                          ),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF999999)),
                        onTap: () => _openChildren(user),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class UserChildrenScreen extends StatefulWidget {
  final String userUid;
  final String userName;
  const UserChildrenScreen({super.key, required this.userUid, required this.userName});

  @override
  State<UserChildrenScreen> createState() => _UserChildrenScreenState();
}

class _UserChildrenScreenState extends State<UserChildrenScreen> {
  final _childService = ChildService();

  Future<void> _toggleApproval(ChildModel c) async {
    await _childService.setApproved(c.id, !c.approved);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('أطفال ${widget.userName}'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: StreamBuilder<List<ChildModel>>(
          stream: _childService.childrenForUserStream(widget.userUid),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final children = snap.data ?? [];
            if (children.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.child_care,
                      size: 64,
                      color: const Color(0xFFCCCCCC),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'لا يوجد أطفال مضافين',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: const Color(0xFF999999),
                          ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'إدارة الموافقة على أطفال المستخدم',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF333333),
                      ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: children.length,
                    itemBuilder: (_, idx) {
                      final c = children[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: c.approved ? const Color(0xFFF0F8F5) : Colors.white,
                          border: Border.all(
                            color:
                                c.approved ? const Color(0xFFB8E6D5) : const Color(0xFFDDDDDD),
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
                                  c.gender == 'male' ? Icons.boy : Icons.girl,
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
                                    c.childName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF333333),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'مواليد: ${c.birthDate}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF666666),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'الجنس: ${c.gender == 'male' ? 'ذكر' : 'أنثى'}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF666666),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: () => _toggleApproval(c),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: c.approved ? const Color(0xFFE8F5E9) : const Color(0xFFF5F5F5),
                                  borderRadius: BorderRadius.circular(50),
                                  border: Border.all(
                                    color: c.approved ? const Color(0xFFC8E6C9) : const Color(0xFFDDDDDD),
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    c.approved ? Icons.check : Icons.close,
                                    color: c.approved ? Colors.green : const Color(0xFF999999),
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
