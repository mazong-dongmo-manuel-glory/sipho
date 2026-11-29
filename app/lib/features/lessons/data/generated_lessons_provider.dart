import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/firebase/firebase_providers.dart';
import '../../auth/data/auth_repository.dart';

class GeneratedLessonRef {
  const GeneratedLessonRef({
    required this.id,
    required this.index,
    required this.title,
  });

  final String id;
  final int index;
  final String title;
}

final generatedLessonsProvider =
    StreamProvider<List<GeneratedLessonRef>>((ref) {
  final uid = ref.watch(authUidProvider);
  if (uid == null) return const Stream.empty();
  return ref.watch(firestoreProvider).collection('users').doc(uid).collection('aiLessons').snapshots().map(
    (snap) {
      final items = <GeneratedLessonRef>[];
      for (final doc in snap.docs) {
        final match = RegExp(r'^gen_(\d+)$').firstMatch(doc.id);
        if (match == null) continue;
        final index = int.tryParse(match.group(1) ?? '') ?? 0;
        if (index < 1) continue;
        final rawTitle = doc.data()['title'];
        items.add(
          GeneratedLessonRef(
            id: doc.id,
            index: index,
            title: rawTitle is String && rawTitle.trim().isNotEmpty
                ? rawTitle.trim()
                : doc.id,
          ),
        );
      }
      items.sort((a, b) => a.index.compareTo(b.index));
      return items;
    },
  );
});
