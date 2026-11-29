import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/firebase/cloud_functions_service.dart';
import '../../../core/firebase/firebase_providers.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_profile_provider.dart';
import '../../expenses/data/expenses_provider.dart';

class InsightCard {
  final String id;
  final String title;
  final String body;
  final String actionStep;
  final String? recommendedLessonId;
  final bool dismissed;

  const InsightCard({
    required this.id,
    required this.title,
    required this.body,
    required this.actionStep,
    this.recommendedLessonId,
    this.dismissed = false,
  });
}

class InsightAdviceStatus {
  const InsightAdviceStatus({this.busy = false, this.errorCode});

  final bool busy;
  final String? errorCode;
}

final insightAdviceStatusProvider =
    StateProvider<InsightAdviceStatus>((ref) => const InsightAdviceStatus());

class InsightsNotifier extends StateNotifier<AsyncValue<InsightCard?>> {
  InsightsNotifier(this._ref) : super(const AsyncValue.loading()) {
    _bind();
    _ref.listen(userProfileProvider, (prev, next) {
      final gainedIncome =
          (prev?.monthlyIncomeCents ?? 0) <= 0 && next.monthlyIncomeCents > 0;
      if (gainedIncome) _retryAfterNumbers();
    });
    _ref.listen(expensesProvider, (prev, next) {
      if ((prev == null || prev.isEmpty) && next.isNotEmpty) {
        _retryAfterNumbers();
      }
    });
  }

  final Ref _ref;
  StreamSubscription? _sub;
  bool _autoRequested = false;
  bool _retriedWithNumbers = false;

  void _bind() {
    _ref.listen<String?>(authUidProvider, (_, uid) {
      _sub?.cancel();
      _autoRequested = false;
      _retriedWithNumbers = false;
      if (uid == null) {
        state = const AsyncValue.data(null);
        return;
      }
      _sub = _ref
          .read(firestoreProvider)
          .collection('users')
          .doc(uid)
          .collection('insights')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots()
          .listen((snap) {
        if (snap.docs.isEmpty) {
          state = const AsyncValue.data(null);
          _requestAdviceIfEmpty();
          return;
        }
        _autoRequested = true;
        _ref.read(insightAdviceStatusProvider.notifier).state =
            const InsightAdviceStatus();
        final d = snap.docs.first;
        final data = d.data();
        if (data['dismissed'] == true) {
          state = const AsyncValue.data(null);
          return;
        }
        state = AsyncValue.data(InsightCard(
          id: d.id,
          title: (data['title'] as String?) ??
              ((data['content'] as String?)?.split('.').first ?? 'Conseil Sipho'),
          body: (data['content'] as String?) ??
              (data['body'] as String?) ??
              '',
          actionStep: (data['actionStep'] as String?) ?? '',
          recommendedLessonId: data['recommendedLessonId'] as String?,
          dismissed: false,
        ));
      }, onError: (e, st) {
        state = AsyncValue.error(e, st);
      });
    }, fireImmediately: true);
  }

  void _retryAfterNumbers() {
    if (_ref.read(insightAdviceStatusProvider).errorCode != 'failed-precondition') {
      return;
    }
    _autoRequested = false;
    _requestAdviceIfEmpty();
  }

  void _requestAdviceIfEmpty() {
    if (_autoRequested) return;
    final uid = _ref.read(authUidProvider);
    if (uid == null) return;
    _autoRequested = true;
    _ref.read(insightAdviceStatusProvider.notifier).state =
        const InsightAdviceStatus(busy: true);
    refresh().then((result) {
      if (result['status'] != 'error') return;
      final code = result['code']?.toString() ?? 'unknown';
      _ref.read(insightAdviceStatusProvider.notifier).state =
          InsightAdviceStatus(errorCode: code);
      if (code == 'failed-precondition' && !_retriedWithNumbers && _hasNumbers()) {
        _retriedWithNumbers = true;
        _autoRequested = false;
        _requestAdviceIfEmpty();
      }
    });
  }

  bool _hasNumbers() {
    if (_ref.read(userProfileProvider).monthlyIncomeCents > 0) return true;
    return _ref.read(expensesProvider).isNotEmpty;
  }

  Future<Map<String, dynamic>> refresh({
    bool acceptQuest = false,
    String focusTopic = 'general',
  }) {
    return _ref.read(cloudFunctionsServiceProvider).generateInsight(
          acceptQuest: acceptQuest,
          focusTopic: focusTopic,
        );
  }

  Future<void> dismiss(String id) async {
    final uid = _ref.read(authUidProvider);
    if (uid == null) return;
    await _ref
        .read(firestoreProvider)
        .collection('users')
        .doc(uid)
        .collection('insights')
        .doc(id)
        .update({'dismissed': true});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final insightsProvider =
    StateNotifierProvider<InsightsNotifier, AsyncValue<InsightCard?>>((ref) {
  return InsightsNotifier(ref);
});
