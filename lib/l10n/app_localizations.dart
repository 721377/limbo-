import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get navProjects;

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'Your data could not be read: {error}'**
  String loadError(String error);

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @dayToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dayToday;

  /// No description provided for @dayTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get dayTomorrow;

  /// No description provided for @dayYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dayYesterday;

  /// No description provided for @mainTasks.
  ///
  /// In en, this message translates to:
  /// **'Main tasks'**
  String get mainTasks;

  /// No description provided for @mainTasksCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max}'**
  String mainTasksCount(int count, int max);

  /// No description provided for @mainTasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'Choose up to {max} tasks that matter most today.'**
  String mainTasksEmpty(int max);

  /// No description provided for @addMainTask.
  ///
  /// In en, this message translates to:
  /// **'Add a main task'**
  String get addMainTask;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @laterEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting. Tasks without a date show up here.'**
  String get laterEmpty;

  /// No description provided for @addLaterTask.
  ///
  /// In en, this message translates to:
  /// **'Add a task for later'**
  String get addLaterTask;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @doneToday.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get doneToday;

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get markDone;

  /// No description provided for @markOpen.
  ///
  /// In en, this message translates to:
  /// **'Mark as not done'**
  String get markOpen;

  /// No description provided for @makeMain.
  ///
  /// In en, this message translates to:
  /// **'Make it a main task today (M)'**
  String get makeMain;

  /// No description provided for @moveToLater.
  ///
  /// In en, this message translates to:
  /// **'Move to Later (M)'**
  String get moveToLater;

  /// No description provided for @deleteTask.
  ///
  /// In en, this message translates to:
  /// **'Delete (Del)'**
  String get deleteTask;

  /// No description provided for @taskDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted “{title}”'**
  String taskDeleted(String title);

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesShort(int minutes);

  /// No description provided for @mainLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'{day} already has {max} main tasks'**
  String mainLimitTitle(String day, int max);

  /// No description provided for @mainLimitBody.
  ///
  /// In en, this message translates to:
  /// **'Which one moves to Later?'**
  String get mainLimitBody;

  /// No description provided for @mainLimitIncoming.
  ///
  /// In en, this message translates to:
  /// **'The one you are adding'**
  String get mainLimitIncoming;

  /// No description provided for @editTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get editTask;

  /// No description provided for @taskTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get taskTitle;

  /// No description provided for @taskTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title'**
  String get taskTitleRequired;

  /// No description provided for @taskProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get taskProject;

  /// No description provided for @noProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get noProject;

  /// No description provided for @taskDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get taskDate;

  /// No description provided for @noDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDate;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get chooseDate;

  /// No description provided for @clearDate.
  ///
  /// In en, this message translates to:
  /// **'Remove the date'**
  String get clearDate;

  /// No description provided for @taskTime.
  ///
  /// In en, this message translates to:
  /// **'Focus time in minutes'**
  String get taskTime;

  /// No description provided for @taskTimeHint.
  ///
  /// In en, this message translates to:
  /// **'{minutes} if empty'**
  String taskTimeHint(int minutes);

  /// No description provided for @reviewBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 unfinished task from an earlier day} other{{count} unfinished tasks from earlier days}}'**
  String reviewBanner(int count);

  /// No description provided for @reviewOpen.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewOpen;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Left from earlier days'**
  String get reviewTitle;

  /// No description provided for @reviewBody.
  ///
  /// In en, this message translates to:
  /// **'Decide what happens to each task. Nothing moves until you choose.'**
  String get reviewBody;

  /// No description provided for @mainTask.
  ///
  /// In en, this message translates to:
  /// **'Main task'**
  String get mainTask;

  /// No description provided for @reviewToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get reviewToday;

  /// No description provided for @reviewOtherDate.
  ///
  /// In en, this message translates to:
  /// **'Another date'**
  String get reviewOtherDate;

  /// No description provided for @reviewLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get reviewLater;

  /// No description provided for @startFocus.
  ///
  /// In en, this message translates to:
  /// **'Start focus (S)'**
  String get startFocus;

  /// No description provided for @startFocusFor.
  ///
  /// In en, this message translates to:
  /// **'Start with another time'**
  String get startFocusFor;

  /// No description provided for @pauseFocus.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseFocus;

  /// No description provided for @resumeFocus.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeFocus;

  /// No description provided for @stopFocus.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopFocus;

  /// No description provided for @miniTimer.
  ///
  /// In en, this message translates to:
  /// **'Mini timer'**
  String get miniTimer;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @timeLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String timeLeft(String time);

  /// No description provided for @nextStepQuestion.
  ///
  /// In en, this message translates to:
  /// **'What is the next step?'**
  String get nextStepQuestion;

  /// No description provided for @nextStepHint.
  ///
  /// In en, this message translates to:
  /// **'One line for the next time you open {project}'**
  String nextStepHint(String project);

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip (Esc)'**
  String get skip;

  /// No description provided for @interruptedTitle.
  ///
  /// In en, this message translates to:
  /// **'{task} was interrupted'**
  String interruptedTitle(String task);

  /// No description provided for @interruptedBody.
  ///
  /// In en, this message translates to:
  /// **'{time} left. Time away was not counted.'**
  String interruptedBody(String time);

  /// No description provided for @endSession.
  ///
  /// In en, this message translates to:
  /// **'End session'**
  String get endSession;

  /// No description provided for @interruptedManyTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} tasks were interrupted'**
  String interruptedManyTitle(int count);

  /// No description provided for @interruptedManyBody.
  ///
  /// In en, this message translates to:
  /// **'Time away was not counted.'**
  String get interruptedManyBody;

  /// No description provided for @resumeAll.
  ///
  /// In en, this message translates to:
  /// **'Resume all'**
  String get resumeAll;

  /// No description provided for @endAll.
  ///
  /// In en, this message translates to:
  /// **'End all'**
  String get endAll;

  /// No description provided for @focusTime.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get focusTime;

  /// No description provided for @focusTimeToday.
  ///
  /// In en, this message translates to:
  /// **'Focus time today'**
  String get focusTimeToday;

  /// No description provided for @focusTimeBoth.
  ///
  /// In en, this message translates to:
  /// **'{today} today, {total} in total'**
  String focusTimeBoth(String today, String total);

  /// No description provided for @focusTimeTotal.
  ///
  /// In en, this message translates to:
  /// **'{total} in total'**
  String focusTimeTotal(String total);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHours(int hours, int minutes);

  /// No description provided for @switchProject.
  ///
  /// In en, this message translates to:
  /// **'Switch project'**
  String get switchProject;

  /// No description provided for @openApp.
  ///
  /// In en, this message translates to:
  /// **'Open {app}'**
  String openApp(String app);

  /// No description provided for @quit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get quit;

  /// No description provided for @panelNoProjects.
  ///
  /// In en, this message translates to:
  /// **'No active projects. Create one in the app to see its time here.'**
  String get panelNoProjects;

  /// No description provided for @panelOtherTasks.
  ///
  /// In en, this message translates to:
  /// **'Other tasks in this project'**
  String get panelOtherTasks;

  /// No description provided for @projectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get projectsTitle;

  /// No description provided for @newProject.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get newProject;

  /// No description provided for @projectsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get projectsEmptyTitle;

  /// No description provided for @projectsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A project keeps its tasks, its next step and your last note in one place.'**
  String get projectsEmptyBody;

  /// No description provided for @groupInLimbo.
  ///
  /// In en, this message translates to:
  /// **'In Limbo'**
  String get groupInLimbo;

  /// No description provided for @groupInLimboHint.
  ///
  /// In en, this message translates to:
  /// **'Active, but with no activity for {days} days. Resume, pause or archive.'**
  String groupInLimboHint(int days);

  /// No description provided for @groupActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get groupActive;

  /// No description provided for @groupPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get groupPaused;

  /// No description provided for @groupArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get groupArchived;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @projectActions.
  ///
  /// In en, this message translates to:
  /// **'Project actions'**
  String get projectActions;

  /// No description provided for @nextStep.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get nextStep;

  /// No description provided for @noNextStep.
  ///
  /// In en, this message translates to:
  /// **'No next step yet'**
  String get noNextStep;

  /// No description provided for @latestNote.
  ///
  /// In en, this message translates to:
  /// **'Latest note'**
  String get latestNote;

  /// No description provided for @lastActivity.
  ///
  /// In en, this message translates to:
  /// **'Last activity'**
  String get lastActivity;

  /// No description provided for @projectStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get projectStatus;

  /// No description provided for @openTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No open tasks} one{1 open task} other{{count} open tasks}}'**
  String openTasks(int count);

  /// No description provided for @activeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Active today} one{Active yesterday} other{Active {days} days ago}}'**
  String activeDaysAgo(int days);

  /// No description provided for @backToProjects.
  ///
  /// In en, this message translates to:
  /// **'Back to projects'**
  String get backToProjects;

  /// No description provided for @projectTasks.
  ///
  /// In en, this message translates to:
  /// **'Open tasks'**
  String get projectTasks;

  /// No description provided for @projectTasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No open tasks in this project.'**
  String get projectTasksEmpty;

  /// No description provided for @addProjectTask.
  ///
  /// In en, this message translates to:
  /// **'Add a task to this project'**
  String get addProjectTask;

  /// No description provided for @editProject.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get editProject;

  /// No description provided for @projectName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get projectName;

  /// No description provided for @projectNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get projectNameRequired;

  /// No description provided for @projectTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get projectTag;

  /// No description provided for @projectTagRequired.
  ///
  /// In en, this message translates to:
  /// **'Use at least one letter or number'**
  String get projectTagRequired;

  /// No description provided for @projectTagTaken.
  ///
  /// In en, this message translates to:
  /// **'Another project already uses #{tag}'**
  String projectTagTaken(String tag);

  /// No description provided for @projectColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get projectColor;

  /// No description provided for @projectColorOption.
  ///
  /// In en, this message translates to:
  /// **'Color {number}'**
  String projectColorOption(int number);

  /// No description provided for @projectFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get projectFolder;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @browse.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get browse;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
