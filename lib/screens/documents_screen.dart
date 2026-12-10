import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/document_item.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class DocumentsScreen extends StatefulWidget {
  final AppState app;
  const DocumentsScreen({super.key, required this.app});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final _picker = ImagePicker();
  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<DocumentItem> _documents = [];
  Uint8List? _bytes;
  String _category = 'medical';

  static const _categories = <String, String>{
    'identity': 'هوية',
    'medical': 'تقرير طبي',
    'prescription': 'وصفة طبية',
    'scan': 'تحاليل وأشعة',
    'referral': 'إحالة طبية',
    'financial': 'مستند مالي',
    'other': 'مستند آخر',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await widget.app.api.getJson('/api/patient/case');
      final docs = data['documents'];
      if (!mounted) return;
      setState(() {
        _documents = docs is List
            ? docs
                .whereType<Map>()
                .map((e) => DocumentItem.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : [];
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await widget.app.handleUnauthorized();
        return;
      }
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'تعذّر تحميل المستندات — تحقق من الاتصال.';
        });
      }
    }
  }

  Future<void> _capture() async {
    setState(() => _error = null);
    try {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        if (!mounted) return;
        setState(() => _error = permission.isPermanentlyDenied
            ? 'الكاميرا ممنوعة — فعّلها من إعدادات التطبيق.'
            : 'نحتاج إذن الكاميرا لتصوير المستند.');
        return;
      }
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
        maxWidth: 2400,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (shot == null) return;
      final bytes = await shot.readAsBytes();
      if (bytes.length > 8 * 1024 * 1024) {
        setState(() => _error = 'حجم الصورة أكبر من 8 ميجابايت — أعد التصوير.');
        return;
      }
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'تعذّر فتح الكاميرا. تأكد من السماح بالوصول إلى الكاميرا.');
    }
  }

  Future<void> _upload() async {
    final bytes = _bytes;
    if (bytes == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await widget.app.api.uploadDocument(
        bytes: bytes,
        fileName: 'capture-$stamp.jpg',
        category: _category,
      );
      if (!mounted) return;
      setState(() {
        _bytes = null;
        _busy = false;
      });
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم رفع المستند — بانتظار مراجعة الإدارة')),
      );
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await widget.app.handleUnauthorized();
        return;
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'تعذّر رفع المستند — تحقق من الاتصال.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        color: kBlue,
        backgroundColor: kCard,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            const PageHeader(
              title: 'المستندات والتقارير',
              subtitle: 'صوّر مستندك بالكاميرا وارفعه إلى ملف حالتك',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: HopeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: kBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.photo_camera_rounded, color: kBlue),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'التقط صورة واضحة للمستند داخل الإطار. '
                            'الحد الأقصى 8 ميجابايت، والمستندات خاصة ولا تظهر للمتبرعين.',
                            style: mutedStyle(size: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_bytes != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          color: Colors.black,
                          constraints: const BoxConstraints(maxHeight: 260),
                          child: Image.memory(_bytes!, fit: BoxFit.contain),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'نوع المستند',
                          isDense: true,
                        ),
                        items: _categories.entries
                            .map((e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(e.value),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _busy ? null : _capture,
                              child: const Text('إعادة التصوير'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: _busy ? null : _upload,
                              child: _busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('إرسال إلى ملف الحالة'),
                            ),
                          ),
                        ],
                      ),
                    ] else
                      FilledButton.icon(
                        onPressed: _busy ? null : _capture,
                        icon: const Icon(Icons.camera_alt_rounded),
                        label: const Text('تصوير مستند بالكاميرا'),
                      ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: kDanger, fontSize: 12.5)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('المستندات المرفوعة',
                  style: TextStyle(
                      color: kText, fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
            if (_loading)
              const LoadingBody()
            else if (_documents.isEmpty)
              const EmptyState(
                icon: Icons.folder_open_rounded,
                title: 'لا توجد مستندات بعد',
                message: 'ابدأ بتصوير هويتك أو تقريرك الطبي. ستظهر المستندات هنا بعد الرفع.',
              )
            else
              ..._documents.map(
                (d) => Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: HopeCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: kGold.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.description_rounded, color: kGold, size: 21),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.originalName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: kText,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 3),
                              Text(
                                '${d.categoryLabel}${d.sizeLabel.isEmpty ? '' : ' · ${d.sizeLabel}'}',
                                style: mutedStyle(size: 11, color: kMuted2),
                              ),
                              if (d.reviewReason.isNotEmpty)
                                Text('سبب المراجعة: ${d.reviewReason}',
                                    style: mutedStyle(size: 10.5, color: kGold)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusPill(
                          label: d.statusLabel,
                          color: d.status == 'verified'
                              ? const Color(0xFF69D39A)
                              : d.status == 'rejected'
                                  ? kDanger
                                  : kGold,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
