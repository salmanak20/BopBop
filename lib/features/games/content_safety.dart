enum ReportCategory { harassment, hate, threat, sexual, personalInfo, other }

class ContentValidationResult {
  const ContentValidationResult(this.accepted, {this.reason});
  final bool accepted;
  final String? reason;
}

/// Heuristic, offline guardrails. This is not a substitute for human or server moderation.
class ContentSafetyService {
  static const _blockedTerms = <String>{
    'fuck',
    'fucking',
    'motherfucker',
    'shit',
    'bullshit',
    'cunt',
    'bitch',
    'asshole',
    'bastard',
    'dickhead',
    'nigger',
    'nigga',
    'faggot',
    'dyke',
    'kike',
    'spic',
    'chink',
    'wetback',
    'retard',
    'rape',
    'rapist',
    'porn',
    'nude',
    'nudes',
    'blowjob',
    'handjob',
    'masturbate',
  };

  /// Terms that also appear across or inside ordinary words, such as "this
  /// picture", "finish it", "a bit chilly", "rap is the best" and "grape".
  static const _ambiguousTerms = <String>{
    'shit', 'cunt', 'dyke', 'kike', 'spic', 'chink', //
    'retard', 'rape', 'rapist', 'porn', 'nude', 'nudes', 'bitch',
  };
  static final _innocentParts = RegExp(
    'grape|scrape|drape|trapez|parapet|rapeseed|therapist|therapeu|'
    'spic(?=[aeiouy])|scunthorpe|retardant',
  );

  /// Finds [term] inside one word, or spelled out by whole words: "s h i t".
  static bool _containsAmbiguous(List<String> words, String term) {
    for (var start = 0; start < words.length; start++) {
      if (words[start].replaceAll(_innocentParts, ' ').contains(term)) {
        return true;
      }
      var joined = '';
      for (
        var i = start;
        i < words.length && joined.length < term.length;
        i++
      ) {
        joined += words[i];
      }
      if (joined == term) return true;
    }
    return false;
  }

  static ContentValidationResult validate(String input) {
    try {
      final value = input.trim();
      if (value.isEmpty)
        return const ContentValidationResult(
          false,
          reason: 'Please enter a short response.',
        );
      if (value.length > 140)
        return const ContentValidationResult(
          false,
          reason: 'Keep your response to 140 characters or fewer.',
        );
      final normalized = _normalize(value);
      if (RegExp(
            r'\b[\w.+-]+@[\w.-]+\.[a-z]{2,}\b',
            caseSensitive: false,
          ).hasMatch(value) ||
          RegExp(r'\b(?:\+?\d[\d ().-]{8,}\d)\b').hasMatch(value) ||
          RegExp(r'\b\d{13,19}\b').hasMatch(value) ||
          RegExp(
            r'\b\d{1,6}\s+\w+(?:\s+\w+){0,3}\s+(street|st|road|rd|avenue|ave|lane|ln|drive|dr)\b',
            caseSensitive: false,
          ).hasMatch(value) ||
          RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}\b').hasMatch(value)) {
        return const ContentValidationResult(
          false,
          reason:
              'Personal contact or account information should not be shared.',
        );
      }
      if (RegExp(
        r'(kill|hurt|attack|shoot|stab|beat)(you|them|him|her|people|someone)',
      ).hasMatch(normalized)) {
        return const ContentValidationResult(
          false,
          reason: 'Threats or encouragement of violence are not allowed.',
        );
      }
      if (RegExp(
        r'(iwill|iamgoingto|lets)(kill|hurt|attack|shoot|stab)',
      ).hasMatch(normalized)) {
        return const ContentValidationResult(
          false,
          reason: 'Threats or encouragement of violence are not allowed.',
        );
      }
      if (RegExp(
        r'\b(you are|youre|your|go)\s+(an?\s+)?(idiot|loser|worthless|pathetic|stupid)\b',
      ).hasMatch(value.toLowerCase())) {
        return const ContentValidationResult(
          false,
          reason: 'Targeted harassment and bullying are not allowed.',
        );
      }
      final words = value
          .split(RegExp(r'\s+'))
          .map(_normalize)
          .where((word) => word.isNotEmpty)
          .toList();
      for (final term in _blockedTerms) {
        if (RegExp(
              '\\b${RegExp.escape(term)}\\b',
              caseSensitive: false,
            ).hasMatch(value) ||
            (_ambiguousTerms.contains(term)
                ? _containsAmbiguous(words, term)
                : normalized.contains(term))) {
          return const ContentValidationResult(
            false,
            reason:
                'Slurs, explicit sexual content, and abusive language are not allowed.',
          );
        }
      }
      return const ContentValidationResult(true);
    } on Object {
      return const ContentValidationResult(
        false,
        reason: 'We could not check that response. Please try again.',
      );
    }
  }

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[\u200B-\u200F\uFEFF]'), '')
      .replaceAll('0', 'o')
      .replaceAll('1', 'i')
      .replaceAll('3', 'e')
      .replaceAll('4', 'a')
      .replaceAll('5', 's')
      .replaceAll('7', 't')
      .replaceAll(RegExp(r'[^a-z0-9]+'), '');
}

class LocalReportManager {
  final Map<int, LocalModerationReport> _reports = {};
  int _nextId = 0;
  bool report(int contentId, ReportCategory category) {
    if (_reports.containsKey(contentId)) return false;
    _reports[contentId] = LocalModerationReport(
      id: _nextId++,
      contentId: contentId,
      category: category,
      status: LocalReportStatus.pending,
    );
    return true;
  }

  bool get isReported => _reports.isNotEmpty;
  bool get hasPending =>
      _reports.values.any((r) => r.status == LocalReportStatus.pending);
  bool contains(int id) => _reports.containsKey(id);
  List<LocalModerationReport> get history => List.unmodifiable(_reports.values);
  LocalModerationReport? getReport(int id) => _reports[id];
  bool isHidden(int id) => _reports[id]?.status == LocalReportStatus.pending;

  void dismiss(int id) {
    final report = _reports[id];
    if (report != null)
      _reports[id] = report.copyWith(status: LocalReportStatus.dismissed);
  }

  void remove(int id) {
    final report = _reports[id];
    if (report != null)
      _reports[id] = report.copyWith(status: LocalReportStatus.removed);
  }

  void reset() {
    _reports.clear();
  }

  void closePending() {
    for (final entry in _reports.entries.toList()) {
      if (entry.value.status == LocalReportStatus.pending) {
        _reports[entry.key] = entry.value.copyWith(
          status: LocalReportStatus.roundEnded,
        );
      }
    }
  }
}

enum LocalReportStatus { pending, dismissed, removed, roundEnded }

class LocalModerationReport {
  const LocalModerationReport({
    required this.id,
    required this.contentId,
    required this.category,
    required this.status,
  });
  final int id;
  final int contentId;
  final ReportCategory category;
  final LocalReportStatus status;
  LocalModerationReport copyWith({LocalReportStatus? status}) =>
      LocalModerationReport(
        id: id,
        contentId: contentId,
        category: category,
        status: status ?? this.status,
      );
}
