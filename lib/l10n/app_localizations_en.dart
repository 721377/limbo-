// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navToday => 'Today';

  @override
  String get navProjects => 'Projects';

  @override
  String loadError(String error) {
    return 'Your data could not be read: $error';
  }

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get undo => 'Undo';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get dayToday => 'Today';

  @override
  String get dayTomorrow => 'Tomorrow';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String get mainTasks => 'Main tasks';

  @override
  String mainTasksCount(int count, int max) {
    return '$count of $max';
  }

  @override
  String mainTasksEmpty(int max) {
    return 'Choose up to $max tasks that matter most today.';
  }

  @override
  String get addMainTask => 'Add a main task';

  @override
  String get later => 'Later';

  @override
  String get laterEmpty =>
      'Nothing waiting. Tasks without a date show up here.';

  @override
  String get addLaterTask => 'Add a task for later';

  @override
  String get upcoming => 'Upcoming';

  @override
  String get doneToday => 'Done today';

  @override
  String get markDone => 'Mark as done';

  @override
  String get markOpen => 'Mark as not done';

  @override
  String get makeMain => 'Make it a main task today (M)';

  @override
  String get moveToLater => 'Move to Later (M)';

  @override
  String get deleteTask => 'Delete (Del)';

  @override
  String taskDeleted(String title) {
    return 'Deleted “$title”';
  }

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String mainLimitTitle(String day, int max) {
    return '$day already has $max main tasks';
  }

  @override
  String get mainLimitBody => 'Which one moves to Later?';

  @override
  String get mainLimitIncoming => 'The one you are adding';

  @override
  String get editTask => 'Edit task';

  @override
  String get taskTitle => 'Title';

  @override
  String get taskTitleRequired => 'Enter a title';

  @override
  String get taskProject => 'Project';

  @override
  String get noProject => 'No project';

  @override
  String get taskDate => 'Date';

  @override
  String get noDate => 'No date';

  @override
  String get chooseDate => 'Choose a date';

  @override
  String get clearDate => 'Remove the date';

  @override
  String get taskTime => 'Focus time in minutes';

  @override
  String taskTimeHint(int minutes) {
    return '$minutes if empty';
  }

  @override
  String reviewBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unfinished tasks from earlier days',
      one: '1 unfinished task from an earlier day',
    );
    return '$_temp0';
  }

  @override
  String get reviewOpen => 'Review';

  @override
  String get reviewTitle => 'Left from earlier days';

  @override
  String get reviewBody =>
      'Decide what happens to each task. Nothing moves until you choose.';

  @override
  String get mainTask => 'Main task';

  @override
  String get reviewToday => 'Today';

  @override
  String get reviewOtherDate => 'Another date';

  @override
  String get reviewLater => 'Not now';

  @override
  String get startFocus => 'Start focus (S)';

  @override
  String get startFocusFor => 'Start with another time';

  @override
  String get pauseFocus => 'Pause';

  @override
  String get resumeFocus => 'Resume';

  @override
  String get stopFocus => 'Stop';

  @override
  String get miniTimer => 'Mini timer';

  @override
  String get paused => 'Paused';

  @override
  String timeLeft(String time) {
    return '$time left';
  }

  @override
  String get nextStepQuestion => 'What is the next step?';

  @override
  String nextStepHint(String project) {
    return 'One line for the next time you open $project';
  }

  @override
  String get skip => 'Skip (Esc)';

  @override
  String interruptedTitle(String task) {
    return '$task was interrupted';
  }

  @override
  String interruptedBody(String time) {
    return '$time left. Time away was not counted.';
  }

  @override
  String get endSession => 'End session';

  @override
  String interruptedManyTitle(int count) {
    return '$count tasks were interrupted';
  }

  @override
  String get interruptedManyBody => 'Time away was not counted.';

  @override
  String get resumeAll => 'Resume all';

  @override
  String get endAll => 'End all';

  @override
  String get focusTime => 'Focus time';

  @override
  String get focusTimeToday => 'Focus time today';

  @override
  String focusTimeBoth(String today, String total) {
    return '$today today, $total in total';
  }

  @override
  String focusTimeTotal(String total) {
    return '$total in total';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get switchProject => 'Switch project';

  @override
  String openApp(String app) {
    return 'Open $app';
  }

  @override
  String get quit => 'Quit';

  @override
  String get panelNoProjects =>
      'No active projects. Create one in the app to see its time here.';

  @override
  String get panelOtherTasks => 'Other tasks in this project';

  @override
  String get projectsTitle => 'Projects';

  @override
  String get newProject => 'New project';

  @override
  String get projectsEmptyTitle => 'No projects yet';

  @override
  String get projectsEmptyBody =>
      'A project keeps its tasks, its next step and your last note in one place.';

  @override
  String get groupInLimbo => 'In Limbo';

  @override
  String groupInLimboHint(int days) {
    return 'Active, but with no activity for $days days. Resume, pause or archive.';
  }

  @override
  String get groupActive => 'Active';

  @override
  String get groupPaused => 'Paused';

  @override
  String get groupArchived => 'Archived';

  @override
  String get resume => 'Resume';

  @override
  String get pause => 'Pause';

  @override
  String get archive => 'Archive';

  @override
  String get projectActions => 'Project actions';

  @override
  String get nextStep => 'Next step';

  @override
  String get noNextStep => 'No next step yet';

  @override
  String get latestNote => 'Latest note';

  @override
  String get lastActivity => 'Last activity';

  @override
  String get projectStatus => 'Status';

  @override
  String openTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open tasks',
      one: '1 open task',
      zero: 'No open tasks',
    );
    return '$_temp0';
  }

  @override
  String activeDaysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Active $days days ago',
      one: 'Active yesterday',
      zero: 'Active today',
    );
    return '$_temp0';
  }

  @override
  String get backToProjects => 'Back to projects';

  @override
  String get projectTasks => 'Open tasks';

  @override
  String get projectTasksEmpty => 'No open tasks in this project.';

  @override
  String get addProjectTask => 'Add a task to this project';

  @override
  String get editProject => 'Edit project';

  @override
  String get projectName => 'Name';

  @override
  String get projectNameRequired => 'Enter a name';

  @override
  String get projectTag => 'Tag';

  @override
  String get projectTagRequired => 'Use at least one letter or number';

  @override
  String projectTagTaken(String tag) {
    return 'Another project already uses #$tag';
  }

  @override
  String get projectColor => 'Color';

  @override
  String projectColorOption(int number) {
    return 'Color $number';
  }

  @override
  String get projectFolder => 'Folder';

  @override
  String get optional => 'Optional';

  @override
  String get browse => 'Browse';

  @override
  String get create => 'Create';
}
