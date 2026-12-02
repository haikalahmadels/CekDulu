/// What the user asked us to check (share intake or manual input).
sealed class ScanInput {
  const ScanInput();
}

class ApkInput extends ScanInput {
  const ApkInput(this.path, this.name);

  /// Private cache copy; deleted once the check finishes.
  final String path;
  final String name;
}

class MessageInput extends ScanInput {
  const MessageInput(this.text);

  final String text;
}

class ImagesInput extends ScanInput {
  const ImagesInput(this.paths);

  final List<String> paths;
}

class UnsupportedInput extends ScanInput {
  const UnsupportedInput();
}

/// A shared file that could not be copied (sender revoked access, I/O error).
class UnreadableInput extends ScanInput {
  const UnreadableInput();
}
