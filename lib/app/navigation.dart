import 'package:flutter_riverpod/flutter_riverpod.dart';

sealed class Destination {
  const Destination();
}

class TodayDestination extends Destination {
  const TodayDestination();
}

class ProjectsDestination extends Destination {
  const ProjectsDestination();
}

class ProjectDestination extends Destination {
  const ProjectDestination(this.projectId);

  final String projectId;
}

final navigationProvider = NotifierProvider<NavigationNotifier, Destination>(
  NavigationNotifier.new,
);

class NavigationNotifier extends Notifier<Destination> {
  @override
  Destination build() => const TodayDestination();

  void go(Destination destination) => state = destination;
}

/// Changes each time Ctrl+N is pressed. The visible page decides what "new"
/// means.
final newItemRequestProvider = NotifierProvider<NewItemRequestNotifier, int>(
  NewItemRequestNotifier.new,
);

class NewItemRequestNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void send() => state++;
}
