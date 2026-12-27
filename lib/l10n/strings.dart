import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'strings_ar.dart';
import 'strings_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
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
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings)!;
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('ar', 'EG'),
    Locale('en'),
  ];

  /// No description provided for @brand.
  ///
  /// In en, this message translates to:
  /// **'AQWAA Academy'**
  String get brand;

  /// No description provided for @slogan.
  ///
  /// In en, this message translates to:
  /// **'Code the future. Learn everything.'**
  String get slogan;

  /// No description provided for @introOne.
  ///
  /// In en, this message translates to:
  /// **'Four paths, one academy'**
  String get introOne;

  /// No description provided for @descOne.
  ///
  /// In en, this message translates to:
  /// **'Explore school subjects, programming, languages and career skills.'**
  String get descOne;

  /// No description provided for @introTwo.
  ///
  /// In en, this message translates to:
  /// **'Learn with your teacher'**
  String get introTwo;

  /// No description provided for @descTwo.
  ///
  /// In en, this message translates to:
  /// **'Watch lessons at your own pace and ask questions in live sessions.'**
  String get descTwo;

  /// No description provided for @introThree.
  ///
  /// In en, this message translates to:
  /// **'Celebrate every step'**
  String get introThree;

  /// No description provided for @descThree.
  ///
  /// In en, this message translates to:
  /// **'Track your progress and earn points as you learn.'**
  String get descThree;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get start;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcome;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get login;

  /// No description provided for @signup.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signup;

  /// No description provided for @forgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get forgot;

  /// No description provided for @recover.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get recover;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Request code'**
  String get send;

  /// No description provided for @otp.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get otp;

  /// No description provided for @hint.
  ///
  /// In en, this message translates to:
  /// **'Demo code 123456 • No message will be sent'**
  String get hint;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get reset;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Password updated. Sign in again.'**
  String get success;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get email;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get name;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phone;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get show;

  /// No description provided for @hide.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hide;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get role;

  /// No description provided for @student.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get student;

  /// No description provided for @parent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get parent;

  /// No description provided for @teacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get teacher;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @demo.
  ///
  /// In en, this message translates to:
  /// **'Quick demo access'**
  String get demo;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'Complete this field'**
  String get requiredField;

  /// No description provided for @badEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get badEmail;

  /// No description provided for @badPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get badPhone;

  /// No description provided for @shortPassword.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get shortPassword;

  /// No description provided for @credentials.
  ///
  /// In en, this message translates to:
  /// **'Check your email and password'**
  String get credentials;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Email already registered'**
  String get duplicate;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'No account with this email'**
  String get unknown;

  /// No description provided for @invalidCode.
  ///
  /// In en, this message translates to:
  /// **'Invalid code. Try again.'**
  String get invalidCode;

  /// No description provided for @failure.
  ///
  /// In en, this message translates to:
  /// **'Unable to load your data'**
  String get failure;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @stage.
  ///
  /// In en, this message translates to:
  /// **'Choose your educational stage'**
  String get stage;

  /// No description provided for @primary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get primary;

  /// No description provided for @middle.
  ///
  /// In en, this message translates to:
  /// **'Preparatory'**
  String get middle;

  /// No description provided for @secondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get secondary;

  /// No description provided for @university.
  ///
  /// In en, this message translates to:
  /// **'University'**
  String get university;

  /// No description provided for @graduate.
  ///
  /// In en, this message translates to:
  /// **'Graduate'**
  String get graduate;

  /// No description provided for @path.
  ///
  /// In en, this message translates to:
  /// **'Choose your learning path'**
  String get path;

  /// No description provided for @school.
  ///
  /// In en, this message translates to:
  /// **'School subjects'**
  String get school;

  /// No description provided for @coding.
  ///
  /// In en, this message translates to:
  /// **'Programming'**
  String get coding;

  /// No description provided for @languages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get languages;

  /// No description provided for @career.
  ///
  /// In en, this message translates to:
  /// **'Career preparation'**
  String get career;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get logout;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get language;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get dark;

  /// No description provided for @hello.
  ///
  /// In en, this message translates to:
  /// **'Welcome, '**
  String get hello;

  /// No description provided for @ready.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready'**
  String get ready;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Change learning preferences'**
  String get edit;

  /// No description provided for @temporary.
  ///
  /// In en, this message translates to:
  /// **'Demo accounts last until the app restarts. Use sample details.'**
  String get temporary;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @courses.
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get courses;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @points.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get points;

  /// No description provided for @streak.
  ///
  /// In en, this message translates to:
  /// **'Day streak'**
  String get streak;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Continue learning'**
  String get resume;

  /// No description provided for @paths.
  ///
  /// In en, this message translates to:
  /// **'Learning paths'**
  String get paths;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Next live session'**
  String get upcoming;

  /// No description provided for @leaders.
  ///
  /// In en, this message translates to:
  /// **'Top students'**
  String get leaders;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search courses or teachers'**
  String get search;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No matching courses'**
  String get noResults;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get clear;

  /// No description provided for @browse.
  ///
  /// In en, this message translates to:
  /// **'Browse courses'**
  String get browse;

  /// No description provided for @suggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested for you'**
  String get suggested;

  /// No description provided for @startCourse.
  ///
  /// In en, this message translates to:
  /// **'Start learning'**
  String get startCourse;

  /// No description provided for @lessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessons;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get currency;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summary;

  /// No description provided for @attachment.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get attachment;

  /// No description provided for @quiz.
  ///
  /// In en, this message translates to:
  /// **'Quiz'**
  String get quiz;

  /// No description provided for @assignment.
  ///
  /// In en, this message translates to:
  /// **'Assignment'**
  String get assignment;

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Mark complete'**
  String get markDone;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get done;

  /// No description provided for @nextLesson.
  ///
  /// In en, this message translates to:
  /// **'Next lesson'**
  String get nextLesson;

  /// No description provided for @videoError.
  ///
  /// In en, this message translates to:
  /// **'Video unavailable'**
  String get videoError;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Save lesson notes'**
  String get download;

  /// No description provided for @task.
  ///
  /// In en, this message translates to:
  /// **'Write two new examples of this concept. Explain your answers and attach your work.'**
  String get task;

  /// No description provided for @pick.
  ///
  /// In en, this message translates to:
  /// **'Select assignment file'**
  String get pick;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Mock submission recorded'**
  String get received;

  /// No description provided for @beginQuiz.
  ///
  /// In en, this message translates to:
  /// **'Start quiz'**
  String get beginQuiz;

  /// No description provided for @answer.
  ///
  /// In en, this message translates to:
  /// **'Choose the correct answer'**
  String get answer;

  /// No description provided for @correct.
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get correct;

  /// No description provided for @incorrect.
  ///
  /// In en, this message translates to:
  /// **'Review the highlighted answer'**
  String get incorrect;

  /// No description provided for @score.
  ///
  /// In en, this message translates to:
  /// **'Your score'**
  String get score;

  /// No description provided for @result.
  ///
  /// In en, this message translates to:
  /// **'Show result'**
  String get result;

  /// No description provided for @again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get again;

  /// No description provided for @report.
  ///
  /// In en, this message translates to:
  /// **'Progress report'**
  String get report;

  /// No description provided for @finished.
  ///
  /// In en, this message translates to:
  /// **'Completed courses'**
  String get finished;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'Learning hours'**
  String get hours;

  /// No description provided for @average.
  ///
  /// In en, this message translates to:
  /// **'Average score'**
  String get average;

  /// No description provided for @quizzes.
  ///
  /// In en, this message translates to:
  /// **'Quizzes taken'**
  String get quizzes;

  /// No description provided for @submitted.
  ///
  /// In en, this message translates to:
  /// **'Assignments submitted'**
  String get submitted;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Lessons in the last seven days'**
  String get week;

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Recommended for review'**
  String get review;

  /// No description provided for @noReview.
  ///
  /// In en, this message translates to:
  /// **'Lessons with quiz scores below 75% will appear here.'**
  String get noReview;

  /// No description provided for @noActivity.
  ///
  /// In en, this message translates to:
  /// **'Start a course to track your progress.'**
  String get noActivity;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @liveNow.
  ///
  /// In en, this message translates to:
  /// **'Session started'**
  String get liveNow;

  /// No description provided for @basicPlan.
  ///
  /// In en, this message translates to:
  /// **'Basic'**
  String get basicPlan;

  /// No description provided for @premiumPlan.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get premiumPlan;

  /// No description provided for @careerPlan.
  ///
  /// In en, this message translates to:
  /// **'Career+'**
  String get careerPlan;

  /// No description provided for @demoFile.
  ///
  /// In en, this message translates to:
  /// **'Only the file name is kept for this demo.'**
  String get demoFile;

  /// No description provided for @fileError.
  ///
  /// In en, this message translates to:
  /// **'Unable to access the file'**
  String get fileError;

  /// No description provided for @courseContent.
  ///
  /// In en, this message translates to:
  /// **'Course content'**
  String get courseContent;

  /// No description provided for @currentLesson.
  ///
  /// In en, this message translates to:
  /// **'Current lesson'**
  String get currentLesson;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @seconds.
  ///
  /// In en, this message translates to:
  /// **'sec'**
  String get seconds;

  /// No description provided for @completedLessons.
  ///
  /// In en, this message translates to:
  /// **'Completed lessons'**
  String get completedLessons;

  /// No description provided for @notFound.
  ///
  /// In en, this message translates to:
  /// **'This content is unavailable'**
  String get notFound;

  /// No description provided for @instructor.
  ///
  /// In en, this message translates to:
  /// **'Instructor'**
  String get instructor;

  /// No description provided for @timeNote.
  ///
  /// In en, this message translates to:
  /// **'Hours are based on the duration of completed videos.'**
  String get timeNote;

  /// No description provided for @recommendedPath.
  ///
  /// In en, this message translates to:
  /// **'Your chosen path'**
  String get recommendedPath;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get live;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Session schedule'**
  String get schedule;

  /// No description provided for @recordings.
  ///
  /// In en, this message translates to:
  /// **'Recordings'**
  String get recordings;

  /// No description provided for @watch.
  ///
  /// In en, this message translates to:
  /// **'Watch recording'**
  String get watch;

  /// No description provided for @join.
  ///
  /// In en, this message translates to:
  /// **'Join now'**
  String get join;

  /// No description provided for @zoomNote.
  ///
  /// In en, this message translates to:
  /// **'Demo sessions open the Zoom test page.'**
  String get zoomNote;

  /// No description provided for @zoomError.
  ///
  /// In en, this message translates to:
  /// **'Could not open Zoom'**
  String get zoomError;

  /// No description provided for @teachers.
  ///
  /// In en, this message translates to:
  /// **'Teachers'**
  String get teachers;

  /// No description provided for @chooseTeacher.
  ///
  /// In en, this message translates to:
  /// **'Choose teacher'**
  String get chooseTeacher;

  /// No description provided for @chosen.
  ///
  /// In en, this message translates to:
  /// **'Selected teacher'**
  String get chosen;

  /// No description provided for @profileTeacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher profile'**
  String get profileTeacher;

  /// No description provided for @teacherSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by teacher name'**
  String get teacherSearch;

  /// No description provided for @experience.
  ///
  /// In en, this message translates to:
  /// **'Years of experience'**
  String get experience;

  /// No description provided for @students.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get students;

  /// No description provided for @best.
  ///
  /// In en, this message translates to:
  /// **'4.8 stars and above'**
  String get best;

  /// No description provided for @noTeachers.
  ///
  /// In en, this message translates to:
  /// **'No matching teachers'**
  String get noTeachers;

  /// No description provided for @rate.
  ///
  /// In en, this message translates to:
  /// **'Rate teacher'**
  String get rate;

  /// No description provided for @rateNote.
  ///
  /// In en, this message translates to:
  /// **'Rate the session you attended'**
  String get rateNote;

  /// No description provided for @clarity.
  ///
  /// In en, this message translates to:
  /// **'Clarity'**
  String get clarity;

  /// No description provided for @punctual.
  ///
  /// In en, this message translates to:
  /// **'Punctuality'**
  String get punctual;

  /// No description provided for @interaction.
  ///
  /// In en, this message translates to:
  /// **'Interaction'**
  String get interaction;

  /// No description provided for @comment.
  ///
  /// In en, this message translates to:
  /// **'Optional comment'**
  String get comment;

  /// No description provided for @submitRating.
  ///
  /// In en, this message translates to:
  /// **'Submit rating'**
  String get submitRating;

  /// No description provided for @rated.
  ///
  /// In en, this message translates to:
  /// **'Rating received'**
  String get rated;

  /// No description provided for @afterSession.
  ///
  /// In en, this message translates to:
  /// **'Rating is available after attendance.'**
  String get afterSession;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @privateChat.
  ///
  /// In en, this message translates to:
  /// **'Individual'**
  String get privateChat;

  /// No description provided for @groups.
  ///
  /// In en, this message translates to:
  /// **'Course groups'**
  String get groups;

  /// No description provided for @question.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get question;

  /// No description provided for @discussion.
  ///
  /// In en, this message translates to:
  /// **'Discussion'**
  String get discussion;

  /// No description provided for @announcement.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get announcement;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get message;

  /// No description provided for @sendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get sendMessage;

  /// No description provided for @attachPhoto.
  ///
  /// In en, this message translates to:
  /// **'Attach image'**
  String get attachPhoto;

  /// No description provided for @attachFile.
  ///
  /// In en, this message translates to:
  /// **'Attach file'**
  String get attachFile;

  /// No description provided for @voice.
  ///
  /// In en, this message translates to:
  /// **'Demo voice note'**
  String get voice;

  /// No description provided for @voiceInfo.
  ///
  /// In en, this message translates to:
  /// **'Simulated voice note • microphone off'**
  String get voiceInfo;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @limit.
  ///
  /// In en, this message translates to:
  /// **'Choose a file up to 5 MB'**
  String get limit;

  /// No description provided for @noMessages.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation'**
  String get noMessages;

  /// No description provided for @localChat.
  ///
  /// In en, this message translates to:
  /// **'Demo chat • messages stay on this device until refresh.'**
  String get localChat;

  /// No description provided for @plans.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get plans;

  /// No description provided for @compare.
  ///
  /// In en, this message translates to:
  /// **'Compare monthly plans'**
  String get compare;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'per month'**
  String get monthly;

  /// No description provided for @subscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get subscribe;

  /// No description provided for @currentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get currentPlan;

  /// No description provided for @payMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get payMethod;

  /// No description provided for @cardPay.
  ///
  /// In en, this message translates to:
  /// **'Paymob card'**
  String get cardPay;

  /// No description provided for @fawry.
  ///
  /// In en, this message translates to:
  /// **'Fawry code'**
  String get fawry;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Mobile wallet'**
  String get wallet;

  /// No description provided for @confirmPay.
  ///
  /// In en, this message translates to:
  /// **'Confirm demo payment'**
  String get confirmPay;

  /// No description provided for @mockPay.
  ///
  /// In en, this message translates to:
  /// **'Simulation only. No real payment or financial data required.'**
  String get mockPay;

  /// No description provided for @simulateFail.
  ///
  /// In en, this message translates to:
  /// **'Simulate a declined payment'**
  String get simulateFail;

  /// No description provided for @declined.
  ///
  /// In en, this message translates to:
  /// **'Payment declined. Your plan is unchanged.'**
  String get declined;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Demo subscription activated'**
  String get paid;

  /// No description provided for @reference.
  ///
  /// In en, this message translates to:
  /// **'Demo reference'**
  String get reference;

  /// No description provided for @seePlans.
  ///
  /// In en, this message translates to:
  /// **'View plans'**
  String get seePlans;

  /// No description provided for @allTracks.
  ///
  /// In en, this message translates to:
  /// **'All learning paths'**
  String get allTracks;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get available;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Not included'**
  String get unavailable;

  /// No description provided for @studentTools.
  ///
  /// In en, this message translates to:
  /// **'Student services'**
  String get studentTools;

  /// No description provided for @noSessions.
  ///
  /// In en, this message translates to:
  /// **'No sessions available'**
  String get noSessions;

  /// No description provided for @allRatings.
  ///
  /// In en, this message translates to:
  /// **'All ratings'**
  String get allRatings;

  /// No description provided for @playDemo.
  ///
  /// In en, this message translates to:
  /// **'Play demo'**
  String get playDemo;

  /// No description provided for @pauseDemo.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseDemo;

  /// No description provided for @showFile.
  ///
  /// In en, this message translates to:
  /// **'Save attachment'**
  String get showFile;

  /// No description provided for @community.
  ///
  /// In en, this message translates to:
  /// **'Student activities'**
  String get community;

  /// No description provided for @rewards.
  ///
  /// In en, this message translates to:
  /// **'Rewards store'**
  String get rewards;

  /// No description provided for @walletPoints.
  ///
  /// In en, this message translates to:
  /// **'Points balance'**
  String get walletPoints;

  /// No description provided for @earn.
  ///
  /// In en, this message translates to:
  /// **'How to earn points'**
  String get earn;

  /// No description provided for @earnLesson.
  ///
  /// In en, this message translates to:
  /// **'Finish a lesson'**
  String get earnLesson;

  /// No description provided for @earnQuiz.
  ///
  /// In en, this message translates to:
  /// **'Pass a quiz for the first time'**
  String get earnQuiz;

  /// No description provided for @earnLive.
  ///
  /// In en, this message translates to:
  /// **'Attend a live session'**
  String get earnLive;

  /// No description provided for @redeem.
  ///
  /// In en, this message translates to:
  /// **'Redeem'**
  String get redeem;

  /// No description provided for @redeemed.
  ///
  /// In en, this message translates to:
  /// **'Redeemed'**
  String get redeemed;

  /// No description provided for @shortfall.
  ///
  /// In en, this message translates to:
  /// **'More points needed'**
  String get shortfall;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'Points history'**
  String get history;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get noHistory;

  /// No description provided for @rankings.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get rankings;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get weekly;

  /// No description provided for @monthlyBoard.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get monthlyBoard;

  /// No description provided for @referrals.
  ///
  /// In en, this message translates to:
  /// **'Referrals'**
  String get referrals;

  /// No description provided for @ambassadors.
  ///
  /// In en, this message translates to:
  /// **'Student ambassadors'**
  String get ambassadors;

  /// No description provided for @become.
  ///
  /// In en, this message translates to:
  /// **'Become an ambassador'**
  String get become;

  /// No description provided for @ambassadorHint.
  ///
  /// In en, this message translates to:
  /// **'Help others get started. Share your code with a new student.'**
  String get ambassadorHint;

  /// No description provided for @yourCode.
  ///
  /// In en, this message translates to:
  /// **'Your invitation code'**
  String get yourCode;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copyCode;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get copied;

  /// No description provided for @shareCode.
  ///
  /// In en, this message translates to:
  /// **'Share code'**
  String get shareCode;

  /// No description provided for @invite.
  ///
  /// In en, this message translates to:
  /// **'Join AQWAA Academy with my code'**
  String get invite;

  /// No description provided for @enterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter a friend\'s code'**
  String get enterCode;

  /// No description provided for @applyCode.
  ///
  /// In en, this message translates to:
  /// **'Use code'**
  String get applyCode;

  /// No description provided for @codeUsed.
  ///
  /// In en, this message translates to:
  /// **'Invitation accepted'**
  String get codeUsed;

  /// No description provided for @codeError.
  ///
  /// In en, this message translates to:
  /// **'Use another ambassador’s valid code once.'**
  String get codeError;

  /// No description provided for @tournaments.
  ///
  /// In en, this message translates to:
  /// **'Tournaments'**
  String get tournaments;

  /// No description provided for @enterCup.
  ///
  /// In en, this message translates to:
  /// **'Join tournament'**
  String get enterCup;

  /// No description provided for @rounds.
  ///
  /// In en, this message translates to:
  /// **'Rounds'**
  String get rounds;

  /// No description provided for @round.
  ///
  /// In en, this message translates to:
  /// **'Round'**
  String get round;

  /// No description provided for @cupDone.
  ///
  /// In en, this message translates to:
  /// **'Tournament complete'**
  String get cupDone;

  /// No description provided for @graduation.
  ///
  /// In en, this message translates to:
  /// **'Graduation party'**
  String get graduation;

  /// No description provided for @gradRule.
  ///
  /// In en, this message translates to:
  /// **'Finish all courses in your chosen path to unlock booking.'**
  String get gradRule;

  /// No description provided for @onlineParty.
  ///
  /// In en, this message translates to:
  /// **'Online • Zoom and e-certificate'**
  String get onlineParty;

  /// No description provided for @localParty.
  ///
  /// In en, this message translates to:
  /// **'In person • printed certificate, gown and photos'**
  String get localParty;

  /// No description provided for @confirmBooking.
  ///
  /// In en, this message translates to:
  /// **'Confirm demo booking'**
  String get confirmBooking;

  /// No description provided for @booked.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmed'**
  String get booked;

  /// No description provided for @bookingRef.
  ///
  /// In en, this message translates to:
  /// **'Booking number'**
  String get bookingRef;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Graduation projects'**
  String get gallery;

  /// No description provided for @viewProject.
  ///
  /// In en, this message translates to:
  /// **'View project'**
  String get viewProject;

  /// No description provided for @timeBank.
  ///
  /// In en, this message translates to:
  /// **'Time bank'**
  String get timeBank;

  /// No description provided for @hoursDonated.
  ///
  /// In en, this message translates to:
  /// **'Volunteer hours'**
  String get hoursDonated;

  /// No description provided for @logHours.
  ///
  /// In en, this message translates to:
  /// **'Log teaching session'**
  String get logHours;

  /// No description provided for @certificate.
  ///
  /// In en, this message translates to:
  /// **'Volunteer certificate'**
  String get certificate;

  /// No description provided for @volunteerRule.
  ///
  /// In en, this message translates to:
  /// **'Teach for five hours to earn a demo certificate. Log each session once.'**
  String get volunteerRule;

  /// No description provided for @training.
  ///
  /// In en, this message translates to:
  /// **'Paid training'**
  String get training;

  /// No description provided for @trainingRule.
  ///
  /// In en, this message translates to:
  /// **'Complete at least one quiz with an overall average of 85% or higher to apply.'**
  String get trainingRule;

  /// No description provided for @applyTraining.
  ///
  /// In en, this message translates to:
  /// **'Apply for project'**
  String get applyTraining;

  /// No description provided for @pendingReview.
  ///
  /// In en, this message translates to:
  /// **'Application under review'**
  String get pendingReview;

  /// No description provided for @simulateReview.
  ///
  /// In en, this message translates to:
  /// **'Simulate acceptance'**
  String get simulateReview;

  /// No description provided for @accepted.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get accepted;

  /// No description provided for @finishTraining.
  ///
  /// In en, this message translates to:
  /// **'Simulate delivery and approval'**
  String get finishTraining;

  /// No description provided for @earnings.
  ///
  /// In en, this message translates to:
  /// **'Demo earnings'**
  String get earnings;

  /// No description provided for @paidTraining.
  ///
  /// In en, this message translates to:
  /// **'Completed and credited'**
  String get paidTraining;

  /// No description provided for @client.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get client;

  /// No description provided for @demoOnly.
  ///
  /// In en, this message translates to:
  /// **'Demo data • no real bookings, earnings or payments.'**
  String get demoOnly;

  /// No description provided for @myRank.
  ///
  /// In en, this message translates to:
  /// **'Your rank'**
  String get myRank;

  /// No description provided for @leaderHint.
  ///
  /// In en, this message translates to:
  /// **'Ranked by points earned before redemptions.'**
  String get leaderHint;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @awardNote.
  ///
  /// In en, this message translates to:
  /// **'Completed five hours of volunteer teaching at AQWAA Academy.'**
  String get awardNote;

  /// No description provided for @trainingTitle.
  ///
  /// In en, this message translates to:
  /// **'Client projects'**
  String get trainingTitle;

  /// No description provided for @pathProgress.
  ///
  /// In en, this message translates to:
  /// **'Path progress'**
  String get pathProgress;

  /// No description provided for @unavailableAction.
  ///
  /// In en, this message translates to:
  /// **'This action is unavailable. Check your eligibility.'**
  String get unavailableAction;

  /// No description provided for @sampleCode.
  ///
  /// In en, this message translates to:
  /// **'Sample invitation code'**
  String get sampleCode;

  /// No description provided for @contribution.
  ///
  /// In en, this message translates to:
  /// **'Teaching topic'**
  String get contribution;

  /// No description provided for @viewCertificate.
  ///
  /// In en, this message translates to:
  /// **'View certificate'**
  String get viewCertificate;

  /// No description provided for @rewardsNote.
  ///
  /// In en, this message translates to:
  /// **'Each reward is available once in this demo.'**
  String get rewardsNote;

  /// No description provided for @family.
  ///
  /// In en, this message translates to:
  /// **'Parent dashboard'**
  String get family;

  /// No description provided for @instructorDesk.
  ///
  /// In en, this message translates to:
  /// **'Teacher dashboard'**
  String get instructorDesk;

  /// No description provided for @adminDesk.
  ///
  /// In en, this message translates to:
  /// **'Admin dashboard'**
  String get adminDesk;

  /// No description provided for @studentId.
  ///
  /// In en, this message translates to:
  /// **'Student ID'**
  String get studentId;

  /// No description provided for @linkChild.
  ///
  /// In en, this message translates to:
  /// **'Link student'**
  String get linkChild;

  /// No description provided for @changeChild.
  ///
  /// In en, this message translates to:
  /// **'Change student'**
  String get changeChild;

  /// No description provided for @linkHint.
  ///
  /// In en, this message translates to:
  /// **'Try the demo student ID S1001'**
  String get linkHint;

  /// No description provided for @badId.
  ///
  /// In en, this message translates to:
  /// **'No active student with this ID'**
  String get badId;

  /// No description provided for @attendance.
  ///
  /// In en, this message translates to:
  /// **'Attendance'**
  String get attendance;

  /// No description provided for @grades.
  ///
  /// In en, this message translates to:
  /// **'Grades'**
  String get grades;

  /// No description provided for @assignments.
  ///
  /// In en, this message translates to:
  /// **'Assignments'**
  String get assignments;

  /// No description provided for @teacherNotes.
  ///
  /// In en, this message translates to:
  /// **'Teacher notes'**
  String get teacherNotes;

  /// No description provided for @weeklyReport.
  ///
  /// In en, this message translates to:
  /// **'Weekly report'**
  String get weeklyReport;

  /// No description provided for @waPreview.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp preview • no messages are sent'**
  String get waPreview;

  /// No description provided for @weeklyOpt.
  ///
  /// In en, this message translates to:
  /// **'Enable weekly WhatsApp reports'**
  String get weeklyOpt;

  /// No description provided for @absenceAlerts.
  ///
  /// In en, this message translates to:
  /// **'Absence alerts'**
  String get absenceAlerts;

  /// No description provided for @absent.
  ///
  /// In en, this message translates to:
  /// **'Absent'**
  String get absent;

  /// No description provided for @present.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get present;

  /// No description provided for @notGraded.
  ///
  /// In en, this message translates to:
  /// **'Awaiting grading'**
  String get notGraded;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveChanges;

  /// No description provided for @editItem.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editItem;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeItem;

  /// No description provided for @confirmRemove.
  ///
  /// In en, this message translates to:
  /// **'Confirm removal'**
  String get confirmRemove;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @pendingApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting admin approval'**
  String get pendingApproval;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get paused;

  /// No description provided for @enabled.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get enabled;

  /// No description provided for @suspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get suspend;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get restore;

  /// No description provided for @newTeacher.
  ///
  /// In en, this message translates to:
  /// **'Add teacher'**
  String get newTeacher;

  /// No description provided for @newStudent.
  ///
  /// In en, this message translates to:
  /// **'Add student'**
  String get newStudent;

  /// No description provided for @directory.
  ///
  /// In en, this message translates to:
  /// **'Find by name or ID'**
  String get directory;

  /// No description provided for @noItems.
  ///
  /// In en, this message translates to:
  /// **'No entries available'**
  String get noItems;

  /// No description provided for @newCourse.
  ///
  /// In en, this message translates to:
  /// **'Create course'**
  String get newCourse;

  /// No description provided for @courseName.
  ///
  /// In en, this message translates to:
  /// **'Course title'**
  String get courseName;

  /// No description provided for @courseLabel.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get courseLabel;

  /// No description provided for @lessonLabel.
  ///
  /// In en, this message translates to:
  /// **'Lesson'**
  String get lessonLabel;

  /// No description provided for @lessonName.
  ///
  /// In en, this message translates to:
  /// **'Lesson title'**
  String get lessonName;

  /// No description provided for @coursePrice.
  ///
  /// In en, this message translates to:
  /// **'Price in EGP'**
  String get coursePrice;

  /// No description provided for @planLabel.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get planLabel;

  /// No description provided for @stageLabel.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get stageLabel;

  /// No description provided for @trackLabel.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get trackLabel;

  /// No description provided for @draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draft;

  /// No description provided for @published.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get published;

  /// No description provided for @contentStudio.
  ///
  /// In en, this message translates to:
  /// **'Lesson studio'**
  String get contentStudio;

  /// No description provided for @pickVideo.
  ///
  /// In en, this message translates to:
  /// **'Select video'**
  String get pickVideo;

  /// No description provided for @newLesson.
  ///
  /// In en, this message translates to:
  /// **'Add lesson'**
  String get newLesson;

  /// No description provided for @newQuiz.
  ///
  /// In en, this message translates to:
  /// **'Add quiz question'**
  String get newQuiz;

  /// No description provided for @newTask.
  ///
  /// In en, this message translates to:
  /// **'Set assignment'**
  String get newTask;

  /// No description provided for @optionLabel.
  ///
  /// In en, this message translates to:
  /// **'Option'**
  String get optionLabel;

  /// No description provided for @correctOption.
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get correctOption;

  /// No description provided for @videoHint.
  ///
  /// In en, this message translates to:
  /// **'Demo upload stores only the file name. Lessons appear after adding a question.'**
  String get videoHint;

  /// No description provided for @videoStub.
  ///
  /// In en, this message translates to:
  /// **'Demo video file'**
  String get videoStub;

  /// No description provided for @newSession.
  ///
  /// In en, this message translates to:
  /// **'Schedule Zoom session'**
  String get newSession;

  /// No description provided for @meetingUrl.
  ///
  /// In en, this message translates to:
  /// **'Zoom meeting link'**
  String get meetingUrl;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get chooseDate;

  /// No description provided for @chooseTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get chooseTime;

  /// No description provided for @badMeeting.
  ///
  /// In en, this message translates to:
  /// **'Choose a future time and an HTTPS link on zoom.us'**
  String get badMeeting;

  /// No description provided for @grading.
  ///
  /// In en, this message translates to:
  /// **'Grade assignments'**
  String get grading;

  /// No description provided for @mark.
  ///
  /// In en, this message translates to:
  /// **'Grade out of 100'**
  String get mark;

  /// No description provided for @feedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedback;

  /// No description provided for @replies.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get replies;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @ratingsReceived.
  ///
  /// In en, this message translates to:
  /// **'Ratings received'**
  String get ratingsReceived;

  /// No description provided for @teacherPay.
  ///
  /// In en, this message translates to:
  /// **'My earnings'**
  String get teacherPay;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get income;

  /// No description provided for @monthlyIncome.
  ///
  /// In en, this message translates to:
  /// **'Monthly revenue'**
  String get monthlyIncome;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @completion.
  ///
  /// In en, this message translates to:
  /// **'Completion'**
  String get completion;

  /// No description provided for @risk.
  ///
  /// In en, this message translates to:
  /// **'Follow-up alerts'**
  String get risk;

  /// No description provided for @lowAttendance.
  ///
  /// In en, this message translates to:
  /// **'Low attendance'**
  String get lowAttendance;

  /// No description provided for @churn.
  ///
  /// In en, this message translates to:
  /// **'Risk of dropping out'**
  String get churn;

  /// No description provided for @inactiveDays.
  ///
  /// In en, this message translates to:
  /// **'Days inactive'**
  String get inactiveDays;

  /// No description provided for @planPrices.
  ///
  /// In en, this message translates to:
  /// **'Plan prices'**
  String get planPrices;

  /// No description provided for @noPlan.
  ///
  /// In en, this message translates to:
  /// **'No subscription'**
  String get noPlan;

  /// No description provided for @platform.
  ///
  /// In en, this message translates to:
  /// **'Platform settings'**
  String get platform;

  /// No description provided for @allowSignup.
  ///
  /// In en, this message translates to:
  /// **'Allow new accounts'**
  String get allowSignup;

  /// No description provided for @attendanceThreshold.
  ///
  /// In en, this message translates to:
  /// **'Attendance alert threshold (%)'**
  String get attendanceThreshold;

  /// No description provided for @daysThreshold.
  ///
  /// In en, this message translates to:
  /// **'Inactivity alert threshold (days)'**
  String get daysThreshold;

  /// No description provided for @accessDenied.
  ///
  /// In en, this message translates to:
  /// **'Account suspended or registration closed.'**
  String get accessDenied;

  /// No description provided for @invalidInput.
  ///
  /// In en, this message translates to:
  /// **'Check the entered values'**
  String get invalidInput;

  /// No description provided for @notAllowed.
  ///
  /// In en, this message translates to:
  /// **'This change is not available'**
  String get notAllowed;

  /// No description provided for @nameTaken.
  ///
  /// In en, this message translates to:
  /// **'Check the name and email. The email must be unique.'**
  String get nameTaken;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @sampleScope.
  ///
  /// In en, this message translates to:
  /// **'Platform totals are estimates. Tables show a demo sample.'**
  String get sampleScope;

  /// No description provided for @childSummary.
  ///
  /// In en, this message translates to:
  /// **'Student summary'**
  String get childSummary;

  /// No description provided for @saveGrade.
  ///
  /// In en, this message translates to:
  /// **'Save grade'**
  String get saveGrade;

  /// No description provided for @noCourse.
  ///
  /// In en, this message translates to:
  /// **'Create a course first'**
  String get noCourse;

  /// No description provided for @noLesson.
  ///
  /// In en, this message translates to:
  /// **'Add a lesson first'**
  String get noLesson;

  /// No description provided for @publishedHint.
  ///
  /// In en, this message translates to:
  /// **'Add a lesson and a question to publish a new course.'**
  String get publishedHint;

  /// No description provided for @pendingWork.
  ///
  /// In en, this message translates to:
  /// **'Pending assignments'**
  String get pendingWork;

  /// No description provided for @managePlan.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get managePlan;

  /// No description provided for @platformName.
  ///
  /// In en, this message translates to:
  /// **'Academy name'**
  String get platformName;

  /// No description provided for @sampleOnly.
  ///
  /// In en, this message translates to:
  /// **'Demo records only • no sign-in credentials created.'**
  String get sampleOnly;

  /// No description provided for @moreMenu.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreMenu;

  /// No description provided for @invalidGrade.
  ///
  /// In en, this message translates to:
  /// **'Enter a number between 0 and 100'**
  String get invalidGrade;

  /// No description provided for @quizQuestions.
  ///
  /// In en, this message translates to:
  /// **'Quiz questions'**
  String get quizQuestions;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSaved;

  /// No description provided for @courseIncome.
  ///
  /// In en, this message translates to:
  /// **'Course earnings'**
  String get courseIncome;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @readAll.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get readAll;

  /// No description provided for @notifyOpt.
  ///
  /// In en, this message translates to:
  /// **'Show unread badge'**
  String get notifyOpt;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @myCertificates.
  ///
  /// In en, this message translates to:
  /// **'My certificates'**
  String get myCertificates;

  /// No description provided for @earnCertificate.
  ///
  /// In en, this message translates to:
  /// **'Finish every lesson in a course or volunteer for five hours to earn a demo certificate.'**
  String get earnCertificate;

  /// No description provided for @completionAward.
  ///
  /// In en, this message translates to:
  /// **'Demo certificate of completion'**
  String get completionAward;

  /// No description provided for @support.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get support;

  /// No description provided for @helpLesson.
  ///
  /// In en, this message translates to:
  /// **'How do I resume a lesson?'**
  String get helpLesson;

  /// No description provided for @helpLessonBody.
  ///
  /// In en, this message translates to:
  /// **'Open the current lesson on Home. Find notes, attachments and the quiz below the video.'**
  String get helpLessonBody;

  /// No description provided for @helpSession.
  ///
  /// In en, this message translates to:
  /// **'What if I miss a session?'**
  String get helpSession;

  /// No description provided for @helpSessionBody.
  ///
  /// In en, this message translates to:
  /// **'Request another time before a session starts or browse recordings. Demo requests leave the original schedule unchanged.'**
  String get helpSessionBody;

  /// No description provided for @helpChat.
  ///
  /// In en, this message translates to:
  /// **'Ask your teacher in chat'**
  String get helpChat;

  /// No description provided for @reschedule.
  ///
  /// In en, this message translates to:
  /// **'Request another time'**
  String get reschedule;

  /// No description provided for @requestedTime.
  ///
  /// In en, this message translates to:
  /// **'Proposed time pending review • demo only'**
  String get requestedTime;

  /// No description provided for @badTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a different time in the future'**
  String get badTime;

  /// No description provided for @badName.
  ///
  /// In en, this message translates to:
  /// **'Enter at least two characters'**
  String get badName;

  /// No description provided for @unreadNotice.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unreadNotice;

  /// No description provided for @readNotice.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get readNotice;

  /// No description provided for @loadingView.
  ///
  /// In en, this message translates to:
  /// **'Loading content'**
  String get loadingView;

  /// No description provided for @pickAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose your account type'**
  String get pickAccount;

  /// No description provided for @signupStudent.
  ///
  /// In en, this message translates to:
  /// **'Student account'**
  String get signupStudent;

  /// No description provided for @signupTeacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher account'**
  String get signupTeacher;

  /// No description provided for @signupParent.
  ///
  /// In en, this message translates to:
  /// **'Parent account'**
  String get signupParent;

  /// No description provided for @studentRights.
  ///
  /// In en, this message translates to:
  /// **'Choose a stage and path, take lessons and quizzes, and track your progress.'**
  String get studentRights;

  /// No description provided for @teacherRights.
  ///
  /// In en, this message translates to:
  /// **'Once approved, create courses, grade assignments and follow your students.'**
  String get teacherRights;

  /// No description provided for @parentRights.
  ///
  /// In en, this message translates to:
  /// **'Link a student ID to view attendance, grades and weekly reports.'**
  String get parentRights;

  /// No description provided for @switchAccountType.
  ///
  /// In en, this message translates to:
  /// **'Change account type'**
  String get switchAccountType;

  /// No description provided for @teacherWait.
  ///
  /// In en, this message translates to:
  /// **'Your account is registered. After approval, sign in with the same email to access your teaching tools.'**
  String get teacherWait;

  /// No description provided for @adminOnly.
  ///
  /// In en, this message translates to:
  /// **'Administrator accounts are managed by the academy.'**
  String get adminOnly;

  /// No description provided for @examHub.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get examHub;

  /// No description provided for @questionBank.
  ///
  /// In en, this message translates to:
  /// **'Question bank'**
  String get questionBank;

  /// No description provided for @examResults.
  ///
  /// In en, this message translates to:
  /// **'Exam results'**
  String get examResults;

  /// No description provided for @examTitle.
  ///
  /// In en, this message translates to:
  /// **'Exam title'**
  String get examTitle;

  /// No description provided for @examNew.
  ///
  /// In en, this message translates to:
  /// **'Create exam'**
  String get examNew;

  /// No description provided for @examTime.
  ///
  /// In en, this message translates to:
  /// **'Duration in minutes'**
  String get examTime;

  /// No description provided for @examPass.
  ///
  /// In en, this message translates to:
  /// **'Pass mark'**
  String get examPass;

  /// No description provided for @examLimit.
  ///
  /// In en, this message translates to:
  /// **'Attempt limit'**
  String get examLimit;

  /// No description provided for @examHint.
  ///
  /// In en, this message translates to:
  /// **'Set 1–360 minutes, 1–100% pass mark and 1–20 attempts. Select at least one question.'**
  String get examHint;

  /// No description provided for @examSelect.
  ///
  /// In en, this message translates to:
  /// **'Choose exam questions'**
  String get examSelect;

  /// No description provided for @examSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Exams keep copies of questions. Edit the draft to refresh before publishing.'**
  String get examSnapshot;

  /// No description provided for @examStart.
  ///
  /// In en, this message translates to:
  /// **'Start exam'**
  String get examStart;

  /// No description provided for @examResume.
  ///
  /// In en, this message translates to:
  /// **'Resume exam'**
  String get examResume;

  /// No description provided for @examFinish.
  ///
  /// In en, this message translates to:
  /// **'Submit exam'**
  String get examFinish;

  /// No description provided for @examTimeHint.
  ///
  /// In en, this message translates to:
  /// **'The clock keeps running if you leave. Saved answers are submitted when time runs out.'**
  String get examTimeHint;

  /// No description provided for @examDone.
  ///
  /// In en, this message translates to:
  /// **'No attempts left'**
  String get examDone;

  /// No description provided for @examWait.
  ///
  /// In en, this message translates to:
  /// **'Awaiting essay grading'**
  String get examWait;

  /// No description provided for @examPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get examPassed;

  /// No description provided for @examFailed.
  ///
  /// In en, this message translates to:
  /// **'Not passed'**
  String get examFailed;

  /// No description provided for @examNumber.
  ///
  /// In en, this message translates to:
  /// **'Attempt'**
  String get examNumber;

  /// No description provided for @examClock.
  ///
  /// In en, this message translates to:
  /// **'Time left'**
  String get examClock;

  /// No description provided for @examEmpty.
  ///
  /// In en, this message translates to:
  /// **'No exams available yet'**
  String get examEmpty;

  /// No description provided for @examWritten.
  ///
  /// In en, this message translates to:
  /// **'Type your answer'**
  String get examWritten;

  /// No description provided for @examReview.
  ///
  /// In en, this message translates to:
  /// **'Grade answers'**
  String get examReview;

  /// No description provided for @examProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get examProgress;

  /// No description provided for @examReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Equal weight per question. Grade each essay from 0 to 100.'**
  String get examReviewHint;

  /// No description provided for @bankAdd.
  ///
  /// In en, this message translates to:
  /// **'Add question'**
  String get bankAdd;

  /// No description provided for @bankPick.
  ///
  /// In en, this message translates to:
  /// **'Pick from bank'**
  String get bankPick;

  /// No description provided for @bankEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add questions to the bank first'**
  String get bankEmpty;

  /// No description provided for @bankSearch.
  ///
  /// In en, this message translates to:
  /// **'Search question text'**
  String get bankSearch;

  /// No description provided for @kindLabel.
  ///
  /// In en, this message translates to:
  /// **'Question type'**
  String get kindLabel;

  /// No description provided for @kindChoice.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get kindChoice;

  /// No description provided for @kindBinary.
  ///
  /// In en, this message translates to:
  /// **'True or false'**
  String get kindBinary;

  /// No description provided for @kindEssay.
  ///
  /// In en, this message translates to:
  /// **'Essay'**
  String get kindEssay;

  /// No description provided for @yesTrue.
  ///
  /// In en, this message translates to:
  /// **'True'**
  String get yesTrue;

  /// No description provided for @noFalse.
  ///
  /// In en, this message translates to:
  /// **'False'**
  String get noFalse;

  /// No description provided for @previewItem.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewItem;

  /// No description provided for @publishItem.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publishItem;

  /// No description provided for @closeExam.
  ///
  /// In en, this message translates to:
  /// **'Stop new attempts'**
  String get closeExam;

  /// No description provided for @closedExam.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closedExam;

  /// No description provided for @reopenExam.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopenExam;

  /// No description provided for @publishCourseFirst.
  ///
  /// In en, this message translates to:
  /// **'Publish a lesson before publishing this exam'**
  String get publishCourseFirst;

  /// No description provided for @lessonBody.
  ///
  /// In en, this message translates to:
  /// **'Lesson content'**
  String get lessonBody;

  /// No description provided for @lessonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit lesson'**
  String get lessonEdit;

  /// No description provided for @addPicture.
  ///
  /// In en, this message translates to:
  /// **'Add image'**
  String get addPicture;

  /// No description provided for @addDocument.
  ///
  /// In en, this message translates to:
  /// **'Attach PDF'**
  String get addDocument;

  /// No description provided for @localMedia.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device or browser. MP4 up to 100 MB, PNG, JPG or PDF up to 10 MB each.'**
  String get localMedia;

  /// No description provided for @invalidMedia.
  ///
  /// In en, this message translates to:
  /// **'Check file type, size and available storage.'**
  String get invalidMedia;

  /// No description provided for @contentHint.
  ///
  /// In en, this message translates to:
  /// **'Add text or at least one file, then preview and publish.'**
  String get contentHint;

  /// No description provided for @liveEdit.
  ///
  /// In en, this message translates to:
  /// **'Saved edits to published lessons are visible immediately.'**
  String get liveEdit;

  /// No description provided for @quickHint.
  ///
  /// In en, this message translates to:
  /// **'Lesson quizzes are automatic. Use Exams for essay questions.'**
  String get quickHint;

  /// No description provided for @adminStudio.
  ///
  /// In en, this message translates to:
  /// **'Manage content across all courses'**
  String get adminStudio;

  /// No description provided for @ownStudio.
  ///
  /// In en, this message translates to:
  /// **'Your course content'**
  String get ownStudio;

  /// No description provided for @examLocked.
  ///
  /// In en, this message translates to:
  /// **'Published exams are locked. Stop new attempts or review results.'**
  String get examLocked;

  /// No description provided for @mediaDownload.
  ///
  /// In en, this message translates to:
  /// **'Download file'**
  String get mediaDownload;

  /// No description provided for @storageWarning.
  ///
  /// In en, this message translates to:
  /// **'Device storage unavailable. Changes are temporary.'**
  String get storageWarning;

  /// No description provided for @examNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'Unanswered'**
  String get examNoAnswer;

  /// No description provided for @lessonWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Move to drafts'**
  String get lessonWithdraw;

  /// No description provided for @lastPublished.
  ///
  /// In en, this message translates to:
  /// **'Keep one published lesson in an active course.'**
  String get lastPublished;

  /// No description provided for @examMin.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get examMin;

  /// No description provided for @examOmitted.
  ///
  /// In en, this message translates to:
  /// **'Some answers are blank. Submit anyway?'**
  String get examOmitted;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'ar':
      {
        switch (locale.countryCode) {
          case 'EG':
            return StringsArEg();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return StringsAr();
    case 'en':
      return StringsEn();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
