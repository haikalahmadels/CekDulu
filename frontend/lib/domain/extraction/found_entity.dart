import '../entities/identifier.dart';

/// Something worth checking found in a message or screenshot. The user can
/// edit this list before a screenshot is checked (PRD F-06 AC3).
sealed class FoundEntity {
  const FoundEntity();
}

class FoundLink extends FoundEntity {
  const FoundLink(this.url);

  final String url;
}

class FoundIdentifier extends FoundEntity {
  const FoundIdentifier(this.ref);

  final IdentifierRef ref;
}

class FoundLender extends FoundEntity {
  const FoundLender(this.name);

  final String name;
}
