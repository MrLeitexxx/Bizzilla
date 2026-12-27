import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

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

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @redo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @width.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get width;

  /// No description provided for @height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get height;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photo;

  /// No description provided for @yourPhoto.
  ///
  /// In en, this message translates to:
  /// **'Your photo'**
  String get yourPhoto;

  /// No description provided for @decimalPoint.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get decimalPoint;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Turn your photos into cross stitch patterns'**
  String get tagline;

  /// No description provided for @newFromPhoto.
  ///
  /// In en, this message translates to:
  /// **'New from a photo'**
  String get newFromPhoto;

  /// No description provided for @openProject.
  ///
  /// In en, this message translates to:
  /// **'Open a project'**
  String get openProject;

  /// No description provided for @unsavedWork.
  ///
  /// In en, this message translates to:
  /// **'Unsaved work'**
  String get unsavedWork;

  /// No description provided for @neverSaved.
  ///
  /// In en, this message translates to:
  /// **'Project that was never saved'**
  String get neverSaved;

  /// No description provided for @lastChanged.
  ///
  /// In en, this message translates to:
  /// **'Last changed {when}'**
  String lastChanged(String when);

  /// No description provided for @deleteUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Delete the unsaved work'**
  String get deleteUnsaved;

  /// No description provided for @deleteUnsavedQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete the unsaved work?'**
  String get deleteUnsavedQuestion;

  /// No description provided for @deleteUnsavedAll.
  ///
  /// In en, this message translates to:
  /// **'This project was never saved, so all of it will be lost.'**
  String get deleteUnsavedAll;

  /// No description provided for @deleteUnsavedPart.
  ///
  /// In en, this message translates to:
  /// **'The project itself stays as it was last saved.'**
  String get deleteUnsavedPart;

  /// No description provided for @yourProjects.
  ///
  /// In en, this message translates to:
  /// **'Your projects'**
  String get yourProjects;

  /// No description provided for @recentProjects.
  ///
  /// In en, this message translates to:
  /// **'Recent projects'**
  String get recentProjects;

  /// No description provided for @noProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects appear here once you save them.'**
  String get noProjects;

  /// No description provided for @deleteNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete {title}'**
  String deleteNamed(String title);

  /// No description provided for @removeFromList.
  ///
  /// In en, this message translates to:
  /// **'Remove from this list'**
  String get removeFromList;

  /// No description provided for @deleteProjectQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String deleteProjectQuestion(String title);

  /// No description provided for @deleteProjectMessage.
  ///
  /// In en, this message translates to:
  /// **'This deletes the project from this device. Copies elsewhere stay.'**
  String get deleteProjectMessage;

  /// No description provided for @notDeleted.
  ///
  /// In en, this message translates to:
  /// **'The project isn’t deleted'**
  String get notDeleted;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About {app}'**
  String about(String app);

  /// No description provided for @legalese.
  ///
  /// In en, this message translates to:
  /// **'© 2026 Leitex and contributors\nFree software under the GNU GPL, version 3 or later. It comes with no warranty.'**
  String get legalese;

  /// No description provided for @credits.
  ///
  /// In en, this message translates to:
  /// **'A modern remake of Cstitch by Tom Klein, with contributions by Simon Norberg and Michele Marino. {app} is a separate project and is not endorsed by them.'**
  String credits(String app);

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @systemLanguage.
  ///
  /// In en, this message translates to:
  /// **'Same as this device'**
  String get systemLanguage;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @stageColors.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get stageColors;

  /// No description provided for @stageCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get stageCompare;

  /// No description provided for @stageEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get stageEdit;

  /// No description provided for @stagePattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get stagePattern;

  /// No description provided for @autosaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The automatic copy couldn’t be written. Please save the project yourself.'**
  String get autosaveFailed;

  /// No description provided for @saveChangesQuestion.
  ///
  /// In en, this message translates to:
  /// **'Save the changes?'**
  String get saveChangesQuestion;

  /// No description provided for @hasUnsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'“{title}” has changes that aren’t saved.'**
  String hasUnsavedChanges(String title);

  /// No description provided for @dontSave.
  ///
  /// In en, this message translates to:
  /// **'Don’t save'**
  String get dontSave;

  /// No description provided for @renameProject.
  ///
  /// In en, this message translates to:
  /// **'Rename the project'**
  String get renameProject;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @renameMenu.
  ///
  /// In en, this message translates to:
  /// **'Rename…'**
  String get renameMenu;

  /// No description provided for @saveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as…'**
  String get saveAs;

  /// No description provided for @saveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save a copy…'**
  String get saveCopy;

  /// No description provided for @information.
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get information;

  /// No description provided for @savePictureMenu.
  ///
  /// In en, this message translates to:
  /// **'Save this picture…'**
  String get savePictureMenu;

  /// No description provided for @infoFile.
  ///
  /// In en, this message translates to:
  /// **'File: {name}'**
  String infoFile(String name);

  /// No description provided for @infoSize.
  ///
  /// In en, this message translates to:
  /// **'Photo: {width} × {height} pixels'**
  String infoSize(int width, int height);

  /// No description provided for @infoColors.
  ///
  /// In en, this message translates to:
  /// **'Colours in the photo: {count}'**
  String infoColors(int count);

  /// No description provided for @infoFileSize.
  ///
  /// In en, this message translates to:
  /// **'File size: {size}'**
  String infoFileSize(String size);

  /// No description provided for @titleNotSaved.
  ///
  /// In en, this message translates to:
  /// **'{title}, not saved'**
  String titleNotSaved(String title);

  /// No description provided for @myPattern.
  ///
  /// In en, this message translates to:
  /// **'My pattern'**
  String get myPattern;

  /// No description provided for @openingProject.
  ///
  /// In en, this message translates to:
  /// **'Opening the project'**
  String get openingProject;

  /// No description provided for @thereIsUnsavedWork.
  ///
  /// In en, this message translates to:
  /// **'There is unsaved work'**
  String get thereIsUnsavedWork;

  /// No description provided for @backupHasUnsaved.
  ///
  /// In en, this message translates to:
  /// **'This project has changes on this device that were never saved. Open and save them first, or delete them on the start screen.'**
  String get backupHasUnsaved;

  /// No description provided for @gettingBackup.
  ///
  /// In en, this message translates to:
  /// **'Getting the backup'**
  String get gettingBackup;

  /// No description provided for @notAPhoto.
  ///
  /// In en, this message translates to:
  /// **'This file isn’t a photo that can be opened.'**
  String get notAPhoto;

  /// No description provided for @notAProject.
  ///
  /// In en, this message translates to:
  /// **'This file isn’t a Bizzilla or Cstitch project or an OXS pattern, or it is damaged.'**
  String get notAProject;

  /// No description provided for @patternTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This pattern is too large to open.'**
  String get patternTooLarge;

  /// No description provided for @leftOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Some things can’t be shown'**
  String get leftOutTitle;

  /// No description provided for @leftOutMessage.
  ///
  /// In en, this message translates to:
  /// **'Bizzilla opened the pattern, but can’t show everything in it the way it was:\n\n{list}\n\nThe original file stays as it is.'**
  String leftOutMessage(String list);

  /// No description provided for @leftOutOther.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 other special stitch or decoration} other{{count} other special stitches or decorations}}'**
  String leftOutOther(int count);

  /// No description provided for @leftOutOutside.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stitch outside the pattern} other{{count} stitches outside the pattern}}'**
  String leftOutOutside(int count);

  /// No description provided for @leftOutNotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note on the pattern} other{{count} notes on the pattern}}'**
  String leftOutNotes(int count);

  /// No description provided for @leftOutMarks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 mark on a stitch that’s done} other{{count} marks on stitches that are done}}'**
  String leftOutMarks(int count);

  /// No description provided for @leftOutAsBackstitch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 daisy stitch or long bead, now shown as backstitch} other{{count} daisy stitches or long beads, now shown as backstitch}}'**
  String leftOutAsBackstitch(int count);

  /// No description provided for @continueQuestion.
  ///
  /// In en, this message translates to:
  /// **'Continue where you left off?'**
  String get continueQuestion;

  /// No description provided for @continueMessage.
  ///
  /// In en, this message translates to:
  /// **'There are changes to this project that were never saved. You can continue with them, or open the project as it was saved.'**
  String get continueMessage;

  /// No description provided for @continueWithChanges.
  ///
  /// In en, this message translates to:
  /// **'Continue with the changes'**
  String get continueWithChanges;

  /// No description provided for @openAsSaved.
  ///
  /// In en, this message translates to:
  /// **'Open as saved'**
  String get openAsSaved;

  /// No description provided for @cantOpen.
  ///
  /// In en, this message translates to:
  /// **'The file can’t be opened'**
  String get cantOpen;

  /// No description provided for @newerFormat.
  ///
  /// In en, this message translates to:
  /// **'This project was made with a newer version. Please update the app.'**
  String get newerFormat;

  /// No description provided for @cantRead.
  ///
  /// In en, this message translates to:
  /// **'The file can’t be read. {reason}'**
  String cantRead(String reason);

  /// No description provided for @saveProject.
  ///
  /// In en, this message translates to:
  /// **'Save the project'**
  String get saveProject;

  /// No description provided for @copySaved.
  ///
  /// In en, this message translates to:
  /// **'Copy saved'**
  String get copySaved;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @notSaved.
  ///
  /// In en, this message translates to:
  /// **'The file isn’t saved'**
  String get notSaved;

  /// No description provided for @cantWrite.
  ///
  /// In en, this message translates to:
  /// **'The file can’t be written. Is there enough space, and are you allowed to save there? {reason}'**
  String cantWrite(String reason);

  /// No description provided for @didntWork.
  ///
  /// In en, this message translates to:
  /// **'That didn’t work'**
  String get didntWork;

  /// No description provided for @brandThreads.
  ///
  /// In en, this message translates to:
  /// **'{brand} threads'**
  String brandThreads(String brand);

  /// No description provided for @useAllColors.
  ///
  /// In en, this message translates to:
  /// **'Use all {brand} colours'**
  String useAllColors(String brand);

  /// No description provided for @colorsToUse.
  ///
  /// In en, this message translates to:
  /// **'Colours to use'**
  String get colorsToUse;

  /// No description provided for @numberOfColors.
  ///
  /// In en, this message translates to:
  /// **'Number of colours'**
  String get numberOfColors;

  /// No description provided for @numberUpTo.
  ///
  /// In en, this message translates to:
  /// **'Enter a number up to {max}'**
  String numberUpTo(String max);

  /// No description provided for @classic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get classic;

  /// No description provided for @natural.
  ///
  /// In en, this message translates to:
  /// **'Natural'**
  String get natural;

  /// No description provided for @classicHint.
  ///
  /// In en, this message translates to:
  /// **'Matches colours the way Cstitch does.'**
  String get classicHint;

  /// No description provided for @naturalHint.
  ///
  /// In en, this message translates to:
  /// **'Matches colours the way the eye sees them.'**
  String get naturalHint;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @choosingColors.
  ///
  /// In en, this message translates to:
  /// **'Choosing the colours'**
  String get choosingColors;

  /// No description provided for @pickHint.
  ///
  /// In en, this message translates to:
  /// **'To make sure a colour is used, tap it in the photo. It’s added to the number above.'**
  String get pickHint;

  /// No description provided for @pickedColors.
  ///
  /// In en, this message translates to:
  /// **'Colours you picked ({count})'**
  String pickedColors(int count);

  /// No description provided for @allBrandColors.
  ///
  /// In en, this message translates to:
  /// **'all {brand} colours'**
  String allBrandColors(String brand);

  /// No description provided for @colorCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 colour} other{{count} colours}}'**
  String colorCount(int count);

  /// No description provided for @brandColorCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 {brand} colour} other{{count} {brand} colours}}'**
  String brandColorCount(int count, String brand);

  /// No description provided for @stitchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stitch} other{{count} stitches}}'**
  String stitchCount(int count);

  /// No description provided for @sizeInStitches.
  ///
  /// In en, this message translates to:
  /// **'{size} stitches'**
  String sizeInStitches(String size);

  /// No description provided for @cantShow.
  ///
  /// In en, this message translates to:
  /// **'This version can’t be shown.'**
  String get cantShow;

  /// No description provided for @deleteVersionQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this version?'**
  String get deleteVersionQuestion;

  /// No description provided for @deleteColorsMessage.
  ///
  /// In en, this message translates to:
  /// **'“{label}” will be deleted. Patterns made from it stay.'**
  String deleteColorsMessage(String label);

  /// No description provided for @deletePatternMessage.
  ///
  /// In en, this message translates to:
  /// **'“{label}” will be deleted, with any changes you made to it.'**
  String deletePatternMessage(String label);

  /// No description provided for @hideLeft.
  ///
  /// In en, this message translates to:
  /// **'Hide the left side'**
  String get hideLeft;

  /// No description provided for @showLeft.
  ///
  /// In en, this message translates to:
  /// **'Show the left side'**
  String get showLeft;

  /// No description provided for @swapSides.
  ///
  /// In en, this message translates to:
  /// **'Swap sides'**
  String get swapSides;

  /// No description provided for @moveSeparately.
  ///
  /// In en, this message translates to:
  /// **'Move sides separately'**
  String get moveSeparately;

  /// No description provided for @moveTogether.
  ///
  /// In en, this message translates to:
  /// **'Move sides together'**
  String get moveTogether;

  /// No description provided for @holdToSee.
  ///
  /// In en, this message translates to:
  /// **'Hold to see: {label}'**
  String holdToSee(String label);

  /// No description provided for @chooseComparison.
  ///
  /// In en, this message translates to:
  /// **'Choose what to compare with'**
  String get chooseComparison;

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @deleteVersion.
  ///
  /// In en, this message translates to:
  /// **'Delete this version'**
  String get deleteVersion;

  /// No description provided for @makingPattern.
  ///
  /// In en, this message translates to:
  /// **'Making the pattern'**
  String get makingPattern;

  /// No description provided for @colorsFirst.
  ///
  /// In en, this message translates to:
  /// **'Go to Colours first, to choose the colours to use.'**
  String get colorsFirst;

  /// No description provided for @patternFrom.
  ///
  /// In en, this message translates to:
  /// **'Pattern from {label}'**
  String patternFrom(String label);

  /// No description provided for @stitchesAndSize.
  ///
  /// In en, this message translates to:
  /// **'{stitches} stitches, {size}'**
  String stitchesAndSize(String stitches, String size);

  /// No description provided for @photoTooSmall.
  ///
  /// In en, this message translates to:
  /// **'The photo is too small for squares of this size'**
  String get photoTooSmall;

  /// No description provided for @smallerSquares.
  ///
  /// In en, this message translates to:
  /// **'Smaller squares'**
  String get smallerSquares;

  /// No description provided for @largerSquares.
  ///
  /// In en, this message translates to:
  /// **'Larger squares'**
  String get largerSquares;

  /// No description provided for @pixelsPerStitch.
  ///
  /// In en, this message translates to:
  /// **'{size} px per stitch'**
  String pixelsPerStitch(String size);

  /// No description provided for @sizeCalculator.
  ///
  /// In en, this message translates to:
  /// **'Finished size'**
  String get sizeCalculator;

  /// No description provided for @median.
  ///
  /// In en, this message translates to:
  /// **'Median'**
  String get median;

  /// No description provided for @medianHint.
  ///
  /// In en, this message translates to:
  /// **'Use the colour nearest to the whole square'**
  String get medianHint;

  /// No description provided for @mostCommon.
  ///
  /// In en, this message translates to:
  /// **'Most common'**
  String get mostCommon;

  /// No description provided for @mostCommonHint.
  ///
  /// In en, this message translates to:
  /// **'Use the colour that covers most of the square'**
  String get mostCommonHint;

  /// No description provided for @makePattern.
  ///
  /// In en, this message translates to:
  /// **'Make pattern'**
  String get makePattern;

  /// No description provided for @patternFirst.
  ///
  /// In en, this message translates to:
  /// **'Make a pattern under Compare first.'**
  String get patternFirst;

  /// No description provided for @sizeResult.
  ///
  /// In en, this message translates to:
  /// **'{stitches} stitches\n{size} when finished\n{pixels} px of the photo per stitch'**
  String sizeResult(String stitches, String size, String pixels);

  /// No description provided for @useThisSize.
  ///
  /// In en, this message translates to:
  /// **'Use this size'**
  String get useThisSize;

  /// No description provided for @inches.
  ///
  /// In en, this message translates to:
  /// **'Inches'**
  String get inches;

  /// No description provided for @inch.
  ///
  /// In en, this message translates to:
  /// **'inch'**
  String get inch;

  /// No description provided for @inchSymbol.
  ///
  /// In en, this message translates to:
  /// **'in'**
  String get inchSymbol;

  /// No description provided for @fabric.
  ///
  /// In en, this message translates to:
  /// **'Fabric'**
  String get fabric;

  /// No description provided for @stitchesPer.
  ///
  /// In en, this message translates to:
  /// **'{count} stitches per {unit}'**
  String stitchesPer(String count, String unit);

  /// No description provided for @stitchesPerUnit.
  ///
  /// In en, this message translates to:
  /// **'Stitches per {unit}'**
  String stitchesPerUnit(String unit);

  /// No description provided for @otherFabric.
  ///
  /// In en, this message translates to:
  /// **'Other…'**
  String get otherFabric;

  /// No description provided for @useThisFabric.
  ///
  /// In en, this message translates to:
  /// **'Use this fabric'**
  String get useThisFabric;

  /// No description provided for @sizeOnFabric.
  ///
  /// In en, this message translates to:
  /// **'{size} on fabric with {count} stitches per {unit}'**
  String sizeOnFabric(String size, String count, String unit);

  /// No description provided for @toolMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get toolMove;

  /// No description provided for @toolMoveHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to move, and use two fingers or the wheel to zoom'**
  String get toolMoveHint;

  /// No description provided for @toolDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw'**
  String get toolDraw;

  /// No description provided for @toolDrawHint.
  ///
  /// In en, this message translates to:
  /// **'Drag over squares to colour them'**
  String get toolDrawHint;

  /// No description provided for @toolFill.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get toolFill;

  /// No description provided for @toolFillHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an area to give all of it the colour'**
  String get toolFillHint;

  /// No description provided for @toolReplaceHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a colour to replace it in the whole pattern'**
  String get toolReplaceHint;

  /// No description provided for @toolDetail.
  ///
  /// In en, this message translates to:
  /// **'Detail'**
  String get toolDetail;

  /// No description provided for @toolDetailHint.
  ///
  /// In en, this message translates to:
  /// **'Mark squares, then recolour them from the photo'**
  String get toolDetailHint;

  /// No description provided for @colorToUse.
  ///
  /// In en, this message translates to:
  /// **'Colour to use'**
  String get colorToUse;

  /// No description provided for @replaceNamed.
  ///
  /// In en, this message translates to:
  /// **'Replace {color}'**
  String replaceNamed(String color);

  /// No description provided for @gridColor.
  ///
  /// In en, this message translates to:
  /// **'Grid colour'**
  String get gridColor;

  /// No description provided for @gridColorMenu.
  ///
  /// In en, this message translates to:
  /// **'Grid colour…'**
  String get gridColorMenu;

  /// No description provided for @alreadyBest.
  ///
  /// In en, this message translates to:
  /// **'These squares already fit the photo best'**
  String get alreadyBest;

  /// No description provided for @patternOptions.
  ///
  /// In en, this message translates to:
  /// **'Pattern options'**
  String get patternOptions;

  /// No description provided for @showGrid.
  ///
  /// In en, this message translates to:
  /// **'Show the grid'**
  String get showGrid;

  /// No description provided for @replaceRareMenu.
  ///
  /// In en, this message translates to:
  /// **'Replace rare colours…'**
  String get replaceRareMenu;

  /// No description provided for @holdForPhoto.
  ///
  /// In en, this message translates to:
  /// **'Hold to see the photo'**
  String get holdForPhoto;

  /// No description provided for @hidePhoto.
  ///
  /// In en, this message translates to:
  /// **'Hide the photo'**
  String get hidePhoto;

  /// No description provided for @showPhoto.
  ///
  /// In en, this message translates to:
  /// **'Show the photo'**
  String get showPhoto;

  /// No description provided for @anyThread.
  ///
  /// In en, this message translates to:
  /// **'Any thread'**
  String get anyThread;

  /// No description provided for @brandOnly.
  ///
  /// In en, this message translates to:
  /// **'{brand} only'**
  String brandOnly(String brand);

  /// No description provided for @fewerColors.
  ///
  /// In en, this message translates to:
  /// **'Fewer colours'**
  String get fewerColors;

  /// No description provided for @moreColors.
  ///
  /// In en, this message translates to:
  /// **'More colours'**
  String get moreColors;

  /// No description provided for @eraseMarks.
  ///
  /// In en, this message translates to:
  /// **'Erase marks'**
  String get eraseMarks;

  /// No description provided for @addDetail.
  ///
  /// In en, this message translates to:
  /// **'Add detail'**
  String get addDetail;

  /// No description provided for @replaceThisColor.
  ///
  /// In en, this message translates to:
  /// **'Replace this colour'**
  String get replaceThisColor;

  /// No description provided for @black.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get black;

  /// No description provided for @grey.
  ///
  /// In en, this message translates to:
  /// **'Grey'**
  String get grey;

  /// No description provided for @white.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get white;

  /// No description provided for @red.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get red;

  /// No description provided for @yellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get yellow;

  /// No description provided for @green.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get green;

  /// No description provided for @blue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get blue;

  /// No description provided for @pink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get pink;

  /// No description provided for @replaceRare.
  ///
  /// In en, this message translates to:
  /// **'Replace rare colours'**
  String get replaceRare;

  /// No description provided for @rareUpTo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Colours with only 1 stitch} other{Colours with {count} or fewer stitches}}'**
  String rareUpTo(int count);

  /// No description provided for @replaceSome.
  ///
  /// In en, this message translates to:
  /// **'Replace {chosen} of {total}'**
  String replaceSome(int chosen, int total);

  /// No description provided for @nothingToReplace.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to replace.'**
  String get nothingToReplace;

  /// No description provided for @becomes.
  ///
  /// In en, this message translates to:
  /// **'{stitches}, becomes {color}'**
  String becomes(String stitches, String color);

  /// No description provided for @fromSquare.
  ///
  /// In en, this message translates to:
  /// **'This square in the photo'**
  String get fromSquare;

  /// No description provided for @fromPattern.
  ///
  /// In en, this message translates to:
  /// **'This pattern'**
  String get fromPattern;

  /// No description provided for @fromPicture.
  ///
  /// In en, this message translates to:
  /// **'A picture'**
  String get fromPicture;

  /// No description provided for @fromFree.
  ///
  /// In en, this message translates to:
  /// **'Any colour'**
  String get fromFree;

  /// No description provided for @chooseFrom.
  ///
  /// In en, this message translates to:
  /// **'Choose from'**
  String get chooseFrom;

  /// No description provided for @now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// No description provided for @use.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get use;

  /// No description provided for @numberOrName.
  ///
  /// In en, this message translates to:
  /// **'Number or name'**
  String get numberOrName;

  /// No description provided for @byNumber.
  ///
  /// In en, this message translates to:
  /// **'By number'**
  String get byNumber;

  /// No description provided for @nothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found.'**
  String get nothingFound;

  /// No description provided for @pictureToChoose.
  ///
  /// In en, this message translates to:
  /// **'Picture to choose a colour from'**
  String get pictureToChoose;

  /// No description provided for @tapTheColor.
  ///
  /// In en, this message translates to:
  /// **'Tap the colour you want.'**
  String get tapTheColor;

  /// No description provided for @anotherPicture.
  ///
  /// In en, this message translates to:
  /// **'Another picture…'**
  String get anotherPicture;

  /// No description provided for @hue.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get hue;

  /// No description provided for @saturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get saturation;

  /// No description provided for @brightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get brightness;

  /// No description provided for @colorNumber.
  ///
  /// In en, this message translates to:
  /// **'Colour number'**
  String get colorNumber;

  /// No description provided for @viewSymbols.
  ///
  /// In en, this message translates to:
  /// **'Symbols'**
  String get viewSymbols;

  /// No description provided for @viewBoth.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get viewBoth;

  /// No description provided for @tooManyColors.
  ///
  /// In en, this message translates to:
  /// **'Too many colours'**
  String get tooManyColors;

  /// No description provided for @tooManyColorsMessage.
  ///
  /// In en, this message translates to:
  /// **'There are {count} symbols, and this pattern has more colours than that. Use “Replace rare colours” under Edit first.'**
  String tooManyColorsMessage(int count);

  /// No description provided for @deleteFinishedQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this pattern?'**
  String get deleteFinishedQuestion;

  /// No description provided for @deleteFinishedMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes its symbols. The stitches stay under Edit, so you can make a pattern from them again.'**
  String get deleteFinishedMessage;

  /// No description provided for @exportPattern.
  ///
  /// In en, this message translates to:
  /// **'Export the pattern'**
  String get exportPattern;

  /// No description provided for @pdfDetails.
  ///
  /// In en, this message translates to:
  /// **'To print, or to use in apps such as Pattern Keeper'**
  String get pdfDetails;

  /// No description provided for @oxsDetails.
  ///
  /// In en, this message translates to:
  /// **'For other cross stitch programs and apps'**
  String get oxsDetails;

  /// No description provided for @onePixel.
  ///
  /// In en, this message translates to:
  /// **'One pixel for each stitch'**
  String get onePixel;

  /// No description provided for @exportNote.
  ///
  /// In en, this message translates to:
  /// **'These files hold only the finished pattern. Your project keeps the photo, all versions and the undo steps.'**
  String get exportNote;

  /// No description provided for @showOverview.
  ///
  /// In en, this message translates to:
  /// **'Show the overview'**
  String get showOverview;

  /// No description provided for @fabricMenu.
  ///
  /// In en, this message translates to:
  /// **'Fabric…'**
  String get fabricMenu;

  /// No description provided for @deleteMenu.
  ///
  /// In en, this message translates to:
  /// **'Delete…'**
  String get deleteMenu;

  /// No description provided for @outdated.
  ///
  /// In en, this message translates to:
  /// **'The stitches have changed since you made this pattern.'**
  String get outdated;

  /// No description provided for @keepBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get keepBoth;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @makeThePattern.
  ///
  /// In en, this message translates to:
  /// **'Make the pattern'**
  String get makeThePattern;

  /// No description provided for @zoomToSymbols.
  ///
  /// In en, this message translates to:
  /// **'Zoom in to the symbols'**
  String get zoomToSymbols;

  /// No description provided for @threads.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get threads;

  /// No description provided for @exportMenu.
  ///
  /// In en, this message translates to:
  /// **'Export…'**
  String get exportMenu;

  /// No description provided for @onlyUnused.
  ///
  /// In en, this message translates to:
  /// **'Only unused symbols'**
  String get onlyUnused;

  /// No description provided for @symbolsSwap.
  ///
  /// In en, this message translates to:
  /// **'A symbol that is in use changes places'**
  String get symbolsSwap;

  /// No description provided for @unused.
  ///
  /// In en, this message translates to:
  /// **'Unused'**
  String get unused;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @actualSize.
  ///
  /// In en, this message translates to:
  /// **'Actual size'**
  String get actualSize;

  /// No description provided for @makingPdf.
  ///
  /// In en, this message translates to:
  /// **'Making the PDF'**
  String get makingPdf;

  /// No description provided for @saveAsPdf.
  ///
  /// In en, this message translates to:
  /// **'Save as PDF'**
  String get saveAsPdf;

  /// No description provided for @pdfIntro.
  ///
  /// In en, this message translates to:
  /// **'For printing, and for apps that follow your progress, such as Pattern Keeper.'**
  String get pdfIntro;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @patternByLabel.
  ///
  /// In en, this message translates to:
  /// **'Pattern by'**
  String get patternByLabel;

  /// No description provided for @photoByLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo by'**
  String get photoByLabel;

  /// No description provided for @licenceOrNotes.
  ///
  /// In en, this message translates to:
  /// **'Licence or notes'**
  String get licenceOrNotes;

  /// No description provided for @insertLicence.
  ///
  /// In en, this message translates to:
  /// **'Insert a licence'**
  String get insertLicence;

  /// No description provided for @paper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get paper;

  /// No description provided for @direction.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get direction;

  /// No description provided for @chart.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get chart;

  /// No description provided for @portrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get portrait;

  /// No description provided for @landscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get landscape;

  /// No description provided for @fewestPages.
  ///
  /// In en, this message translates to:
  /// **'Fewest pages'**
  String get fewestPages;

  /// No description provided for @symbolsOnly.
  ///
  /// In en, this message translates to:
  /// **'Symbols only'**
  String get symbolsOnly;

  /// No description provided for @coloredEdges.
  ///
  /// In en, this message translates to:
  /// **'Coloured edges'**
  String get coloredEdges;

  /// No description provided for @colorsBehind.
  ///
  /// In en, this message translates to:
  /// **'Colours behind the symbols'**
  String get colorsBehind;

  /// No description provided for @acrossPage.
  ///
  /// In en, this message translates to:
  /// **'Stitches across a page: {count} (symbols of {size} mm)'**
  String acrossPage(int count, String size);

  /// No description provided for @thickLines.
  ///
  /// In en, this message translates to:
  /// **'Thick line after every {count} stitches'**
  String thickLines(int count);

  /// No description provided for @includePhoto.
  ///
  /// In en, this message translates to:
  /// **'Include the photo'**
  String get includePhoto;

  /// No description provided for @includeMap.
  ///
  /// In en, this message translates to:
  /// **'Include a map of the pages'**
  String get includeMap;

  /// No description provided for @warnWide.
  ///
  /// In en, this message translates to:
  /// **'Pattern Keeper may not read pages with 100 or more stitches across.'**
  String get warnWide;

  /// No description provided for @warnLandscape.
  ///
  /// In en, this message translates to:
  /// **'Pattern Keeper works best with portrait pages.'**
  String get warnLandscape;

  /// No description provided for @warnLarge.
  ///
  /// In en, this message translates to:
  /// **'Some apps can’t read patterns with more than 999 stitches on a side.'**
  String get warnLarge;

  /// No description provided for @pageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String pageCount(int count);

  /// No description provided for @saveMenu.
  ///
  /// In en, this message translates to:
  /// **'Save…'**
  String get saveMenu;

  /// No description provided for @allRights.
  ///
  /// In en, this message translates to:
  /// **'All rights reserved'**
  String get allRights;

  /// No description provided for @allRightsText.
  ///
  /// In en, this message translates to:
  /// **'All rights reserved.'**
  String get allRightsText;

  /// No description provided for @personalUse.
  ///
  /// In en, this message translates to:
  /// **'Personal use only'**
  String get personalUse;

  /// No description provided for @personalUseText.
  ///
  /// In en, this message translates to:
  /// **'You may stitch this pattern for yourself or as a gift. Please don’t sell or share the pattern.'**
  String get personalUseText;

  /// No description provided for @noRights.
  ///
  /// In en, this message translates to:
  /// **'CC0 1.0 (no rights reserved)'**
  String get noRights;

  /// No description provided for @pageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String pageOf(int page, int total);

  /// No description provided for @patternBy.
  ///
  /// In en, this message translates to:
  /// **'Pattern by {name}'**
  String patternBy(String name);

  /// No description provided for @photoBy.
  ///
  /// In en, this message translates to:
  /// **'Photo by {name}'**
  String photoBy(String name);

  /// No description provided for @finishedPicture.
  ///
  /// In en, this message translates to:
  /// **'Finished picture'**
  String get finishedPicture;

  /// No description provided for @squaresAndStitches.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} squares, {stitches}'**
  String squaresAndStitches(int width, int height, String stitches);

  /// No description provided for @threadsContinued.
  ///
  /// In en, this message translates to:
  /// **'Threads, continued'**
  String get threadsContinued;

  /// No description provided for @pages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get pages;

  /// No description provided for @partOfChart.
  ///
  /// In en, this message translates to:
  /// **'columns {firstColumn}–{lastColumn}, rows {firstRow}–{lastRow}'**
  String partOfChart(
    int firstColumn,
    int lastColumn,
    int firstRow,
    int lastRow,
  );

  /// No description provided for @similarTo.
  ///
  /// In en, this message translates to:
  /// **'Similar to {thread}'**
  String similarTo(String thread);

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @notConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get notConnected;

  /// No description provided for @disconnectQuestion.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Google Drive?'**
  String get disconnectQuestion;

  /// No description provided for @disconnectMessage.
  ///
  /// In en, this message translates to:
  /// **'New changes will no longer be backed up. The backups you have stay in your Google Drive.'**
  String get disconnectMessage;

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep a copy of your projects in your own Google Drive'**
  String get backupTitle;

  /// No description provided for @backupIntro.
  ///
  /// In en, this message translates to:
  /// **'Each time you save a project, Bizzilla also saves it in a folder named Bizzilla in your Google Drive. You can open it again on this or another device.\n\nBizzilla can only see files that it made itself, and nobody else gets your projects.\n\nA project holds your photo, without its GPS location. Keep that in mind if you share the folder.'**
  String get backupIntro;

  /// No description provided for @allowAccess.
  ///
  /// In en, this message translates to:
  /// **'Choose your Google account and allow access to continue.'**
  String get allowAccess;

  /// No description provided for @connectDrive.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Drive'**
  String get connectDrive;

  /// No description provided for @backingUp.
  ///
  /// In en, this message translates to:
  /// **'Backing up…'**
  String get backingUp;

  /// No description provided for @waitingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 project is waiting for its backup} other{{count} projects are waiting for their backup}}'**
  String waitingCount(int count);

  /// No description provided for @backedUp.
  ///
  /// In en, this message translates to:
  /// **'New saves are backed up by themselves'**
  String get backedUp;

  /// No description provided for @backUpNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backUpNow;

  /// No description provided for @yourBackups.
  ///
  /// In en, this message translates to:
  /// **'Your backups'**
  String get yourBackups;

  /// No description provided for @noBackups.
  ///
  /// In en, this message translates to:
  /// **'There are none yet.'**
  String get noBackups;

  /// No description provided for @lastBackup.
  ///
  /// In en, this message translates to:
  /// **'Last backup {when}'**
  String lastBackup(String when);

  /// No description provided for @openCopy.
  ///
  /// In en, this message translates to:
  /// **'Open a copy'**
  String get openCopy;

  /// No description provided for @driveSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Google Drive is no longer connected. Connect it again.'**
  String get driveSignedOut;

  /// No description provided for @backupDamaged.
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged or was changed in Google Drive.'**
  String get backupDamaged;

  /// No description provided for @driveNoAddress.
  ///
  /// In en, this message translates to:
  /// **'Google Drive gave no address.'**
  String get driveNoAddress;

  /// No description provided for @driveIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Google Drive didn’t store the whole file.'**
  String get driveIncomplete;

  /// No description provided for @driveUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Google Drive can’t be reached. Check your internet connection.'**
  String get driveUnreachable;

  /// No description provided for @driveFull.
  ///
  /// In en, this message translates to:
  /// **'Your Google Drive is full.'**
  String get driveFull;

  /// No description provided for @driveApiOff.
  ///
  /// In en, this message translates to:
  /// **'The Google Drive API is turned off for this app.'**
  String get driveApiOff;

  /// No description provided for @driveNoAccess.
  ///
  /// In en, this message translates to:
  /// **'Bizzilla has no access to Google Drive. Disconnect, connect again and allow it.'**
  String get driveNoAccess;

  /// No description provided for @driveFileGone.
  ///
  /// In en, this message translates to:
  /// **'This file is no longer in Google Drive.'**
  String get driveFileGone;

  /// No description provided for @driveError.
  ///
  /// In en, this message translates to:
  /// **'Google returned an error ({status}). Try again later.'**
  String driveError(int status);

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add a Google account in the settings of your device first.'**
  String get addAccount;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in with Google. Check your internet connection and try again. ({details})'**
  String signInFailed(String details);

  /// No description provided for @noBrowser.
  ///
  /// In en, this message translates to:
  /// **'Could not open the browser.'**
  String get noBrowser;

  /// No description provided for @accessNotGiven.
  ///
  /// In en, this message translates to:
  /// **'Bizzilla did not get access to Google Drive. Connect again and allow it.'**
  String get accessNotGiven;

  /// No description provided for @almostDone.
  ///
  /// In en, this message translates to:
  /// **'Almost done'**
  String get almostDone;

  /// No description provided for @closePage.
  ///
  /// In en, this message translates to:
  /// **'You can close this page and go back to Bizzilla.'**
  String get closePage;

  /// No description provided for @signInError.
  ///
  /// In en, this message translates to:
  /// **'Google returned an error ({status}) while signing in. Try again later.'**
  String signInError(int status);

  /// No description provided for @cantBackUpDamaged.
  ///
  /// In en, this message translates to:
  /// **'“{title}” can’t be read, so it isn’t backed up.'**
  String cantBackUpDamaged(String title);

  /// No description provided for @cantBackUpFile.
  ///
  /// In en, this message translates to:
  /// **'“{title}” can’t be opened, so it isn’t backed up. {reason}'**
  String cantBackUpFile(String title, String reason);

  /// No description provided for @zoomWidth.
  ///
  /// In en, this message translates to:
  /// **'Fit the width'**
  String get zoomWidth;

  /// No description provided for @zoomHeight.
  ///
  /// In en, this message translates to:
  /// **'Fit the height'**
  String get zoomHeight;

  /// No description provided for @infoShown.
  ///
  /// In en, this message translates to:
  /// **'On screen: {label}'**
  String infoShown(String label);

  /// No description provided for @sharePicture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get sharePicture;

  /// No description provided for @sharePictureDetails.
  ///
  /// In en, this message translates to:
  /// **'PNG, to look at or share'**
  String get sharePictureDetails;

  /// No description provided for @smallPicture.
  ///
  /// In en, this message translates to:
  /// **'Small picture'**
  String get smallPicture;

  /// No description provided for @helpFor.
  ///
  /// In en, this message translates to:
  /// **'Help for this step'**
  String get helpFor;

  /// No description provided for @helpStart.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get helpStart;

  /// No description provided for @helpStartText.
  ///
  /// In en, this message translates to:
  /// **'Bizzilla turns a photo into a cross stitch pattern in four steps. The tabs at the bottom follow them:\n\n1. Colours: choose how many thread colours to use.\n2. Compare: see which version looks best, and divide it into stitches.\n3. Edit: change stitches and colours by hand. You can also leave it as it is.\n4. Pattern: give each colour a symbol, and save the pattern as a PDF.\n\nThe first time, each step opens once the one before it is done. You can go back to an earlier step at any time. Each new attempt becomes another version, so you never lose the ones you have. Delete versions that you don’t need.\n\nIf this is your first pattern, keep the settings as they are, press the main button in each step, and look around afterwards.\n\nYou can also start without a photo. Press Blank canvas on the start screen, choose a size, and draw your own pattern. It then has only the steps Edit and Pattern.\n\nOpen a project also opens patterns from other cross stitch programs, if they are OXS files. That starts a new project without a photo, and the original file stays as it is. The pattern gets Bizzilla’s own symbols. If there is something that Bizzilla can’t show, such as buttons, it tells you.'**
  String get helpStartText;

  /// No description provided for @helpColorsText.
  ///
  /// In en, this message translates to:
  /// **'A photo has thousands of colours. Here you choose the few that you’ll stitch with.\n\n• Crop and adjust photo: turn, straighten or crop the photo, or change its brightness and colours. A photo that shows mostly what you want to stitch gives the best pattern. It’s best to do this first, because later it starts a new project.\n• Number of colours: Bizzilla picks the threads that suit the photo best. More colours give more detail, but more work.\n• Colours to use: DMC, Anchor, Madeira or Cosmo threads, or any colours at all.\n• Only my threads: use just the threads you already have. Press the button beside it to mark them, or choose My threads in the menu of the start screen. The list stays on this device, and you can save it as a file to move it to another one.\n• Use all colours: every part of the photo gets the nearest thread, however many that takes.\n• Blended threads: with one strand each of two threads in the needle, you get a shade in between. Choose how many blends to use at most. They’re made of threads that the pattern has anyway.\n• Picked colours: small but important colours, such as eyes, can get lost. Tap them in the photo to make sure they’re used.\n• Classic matches colours like Cstitch. Natural matches them more like the eye does. Try both, and see which suits your photo.\n\nPress Create when you’re ready.'**
  String get helpColorsText;

  /// No description provided for @helpCompareText.
  ///
  /// In en, this message translates to:
  /// **'Choose a version from the list above the picture. On a wide screen you see two side by side, and on a phone you hold the button below the picture to see the other.\n\nThen choose how many pixels of the photo become one stitch. Larger squares give a smaller pattern with less detail. Or press the ruler to choose the finished size: how many stitches you want, or how wide or tall it should be on your fabric.\n\n• Median gives each stitch the colour that is nearest to its whole square. This usually looks best.\n• Most common gives it the colour that covers most of the square.\n\nPress Make pattern to continue.\n\nOr press Outlines and edges first, to find details that full stitches can’t show. Thin dark lines become backstitch, which works best for drawings, cartoons and logos. Slanted edges become smoother with three-quarter and quarter stitches. Turn each on or off, or ask for fewer or more, and hold the buttons on the picture to compare with the photo or with full stitches only.'**
  String get helpCompareText;

  /// No description provided for @helpEditText.
  ///
  /// In en, this message translates to:
  /// **'Here you can improve the pattern by hand. Every change can be undone, even after you close the project and open it again.\n\n• Move: look around without changing anything.\n• Draw: drag over squares to colour them.\n• Shapes: with Draw and full stitches, the button beside the kinds of stitch offers lines, rectangles, circles and ovals. Drag from one end or corner to the other. On a computer, hold Shift for a straight line, a square or a circle.\n• Symmetry: with Draw and Fill, the button with two triangles makes everything appear mirrored too: left and right, top and bottom, or both. A dashed line shows the middle. With Move the middle, you can put it on a line, or on the squares themselves.\n• Fill: colour a connected area.\n• Replace: change a colour in the whole pattern.\n• Part stitches and backstitch: with Draw, choose what to stitch. Three-quarter, half and quarter stitches go to the corner of the square that you tap. A full stitch that loses a corner becomes a three-quarter stitch. For backstitch, drag from one corner of a square to another.\n• French knots and beads: with Draw, the last two kinds of stitch. Tap the middle, edge or corner of a square, or drag to the right place and let go. They go on top of the stitches, and stay if you change what is under them. A bead has the colour you chose, so look for a bead that is close to it.\n• Eraser: with Draw, Fill or Replace, leaves bare fabric instead of a colour. Squares without a stitch have a small dot. To leave out the background of a photo, choose Replace and Eraser, and tap its colours.\n• Detail: mark squares, for example around the eyes, and press Add detail. They get new colours straight from the photo.\n• Select, copy and paste: drag to select an area. Then drag inside it to move the stitches, or copy, mirror, turn or take them out. You can paste into another project too. What you move, paste or insert only becomes part of the pattern when you press Place.\n• Insert, the button with a plus beside the tools: puts text, motifs and borders in your pattern, whichever tool you are using.\n• Text, under Insert: writes words in letters of cross stitch. For small text there are letters of backstitch, with French knots for the dots. Or take the letters from a font on this device, in any height. Thin fonts look better with thicker lines, and most fonts need capitals of at least 12 stitches.\n• Motifs and borders, under Insert: small pictures to put in your pattern, once or as a border around it. To make one of your own, select it and choose Save the selection. Your motifs are there in every project. They stay on this device, so save the ones you want to keep as a file too. You can also open OXS files with small patterns from elsewhere.\n\nThe coloured button shows the colour you’re using. Tap it to choose another, or hold your finger on a square to pick up its colour. One of the choices there is a blend of two threads. Highlight one colour, the light bulb, makes everything else fade, so that you can see where this colour is.\n\nFabric colour, in the menu at the top, shows the pattern on coloured fabric. It’s the same for all patterns of a project.\n\nCanvas size, in the same menu, adds rows and columns on any side, for a border or some text, or takes them away. Trim bare fabric cuts the empty edges off. You see what would be lost before you agree.\n\nWith a mouse, the right button picks up a colour, or removes marks when you use Detail. The middle button chooses a colour for a square, or moves the picture when you drag.\n\nSome colours may be used for only a few stitches. The button Replace rare colours swaps them for similar ones so that you need fewer threads. Remove single stitches looks for stitches with no neighbour of the same colour, and shows what the pattern looks like without them.'**
  String get helpEditText;

  /// No description provided for @helpPatternText.
  ///
  /// In en, this message translates to:
  /// **'Each colour now has a symbol. Zoom in to see them. The small overview shows where you are, and you can drag in it to go somewhere else.\n\nTo change a symbol, tap a square and then the button with its thread. You can also choose the thread in the list. To see where a colour is, tap a stitch and turn on Highlight one colour, the light bulb.\n\nA French knot is a ring around the symbol of its colour, and a bead is a double ring. In the PDF, they have a list of their own.\n\nNo symbol is another one turned or mirrored. Patterns made before version 1.2 keep the symbols they had, in case you’re already stitching. To give one the new symbols, delete the pattern in this step and make it again.\n\nThe list also shows about how many skeins you need. That’s for crosses with two strands and backstitches with one, and French knots, from skeins of 8 metres, with some thread to spare. Your own stitching may need more or less.\n\nShopping list, above the list, shows which of these threads you still need. Tick a thread when you have enough of it, or copy the list to take it with you.\n\nPress Export when the pattern is ready:\n\n• PDF: to print, or to use in an app that follows your progress, such as Pattern Keeper. It holds the thread list and the numbered pages. Pattern Keeper asks you for the two numbers of each blended thread.\n• OXS: for other cross stitch programs.\n• Picture: to look at or share.\n\nIf you edit the stitches later, this step offers to update the pattern. Colours keep their symbols.'**
  String get helpPatternText;

  /// No description provided for @helpSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving and backup'**
  String get helpSaving;

  /// No description provided for @helpSavingText.
  ///
  /// In en, this message translates to:
  /// **'A project holds everything: the original photo, all versions, and every step you can undo. Save it often.\n\nBizzilla also keeps an automatic copy while you work. If the app closes unexpectedly, that copy is on the start screen under Unsaved work.\n\nBizzilla works without the internet, so your projects are only on this device. To be safe, choose Save a copy in the menu of a project, and keep the copy on another device or a USB stick.\n\nCameras often store where a photo was taken. Bizzilla removes that GPS location from its own copy when you open a photo, so your projects don’t reveal it. Your original file stays as it is.'**
  String get helpSavingText;

  /// No description provided for @helpCstitch.
  ///
  /// In en, this message translates to:
  /// **'Projects from Cstitch'**
  String get helpCstitch;

  /// No description provided for @helpCstitchText.
  ///
  /// In en, this message translates to:
  /// **'Open a project also opens .xst files from the original Cstitch, with their versions, changes and symbols. Your old file stays as it is, because Bizzilla saves a new project.\n\nAn .xst file doesn’t store the drawings of its symbols, only their numbers. On some computers Cstitch used other symbols for the same numbers. If you’re already stitching from a printed Cstitch pattern, compare a few symbols first.\n\nCstitch gave the darkest colour a blank square. Bizzilla gives it a symbol, because apps can’t read blank squares.'**
  String get helpCstitchText;

  /// No description provided for @helpThreads.
  ///
  /// In en, this message translates to:
  /// **'About thread colours'**
  String get helpThreads;

  /// No description provided for @helpThreadsText.
  ///
  /// In en, this message translates to:
  /// **'The makers don’t publish the exact screen colours of their threads. The colours in this app are close, but not exact, and every screen shows them differently. Compare the real threads before you buy many of them.\n\nDMC, Anchor, Madeira and Cosmo have nothing to do with this app and don’t endorse it.'**
  String get helpThreadsText;

  /// No description provided for @helpKeys.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get helpKeys;

  /// No description provided for @keyNew.
  ///
  /// In en, this message translates to:
  /// **'New from a photo (start screen)'**
  String get keyNew;

  /// No description provided for @keyOpen.
  ///
  /// In en, this message translates to:
  /// **'Open a project (start screen)'**
  String get keyOpen;

  /// No description provided for @keyStages.
  ///
  /// In en, this message translates to:
  /// **'Go to a step'**
  String get keyStages;

  /// No description provided for @keyNext.
  ///
  /// In en, this message translates to:
  /// **'Do the main action of this step'**
  String get keyNext;

  /// No description provided for @keyZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom in and out'**
  String get keyZoom;

  /// No description provided for @keyWheel.
  ///
  /// In en, this message translates to:
  /// **'Zoom at the pointer'**
  String get keyWheel;

  /// No description provided for @wheel.
  ///
  /// In en, this message translates to:
  /// **'Mouse wheel'**
  String get wheel;

  /// No description provided for @keyVersions.
  ///
  /// In en, this message translates to:
  /// **'Previous or next version'**
  String get keyVersions;

  /// No description provided for @keyTools.
  ///
  /// In en, this message translates to:
  /// **'Choose a tool in Edit'**
  String get keyTools;

  /// No description provided for @keyEscape.
  ///
  /// In en, this message translates to:
  /// **'Clear the marks or the selection'**
  String get keyEscape;

  /// No description provided for @arrows.
  ///
  /// In en, this message translates to:
  /// **'Up/Down'**
  String get arrows;

  /// No description provided for @shift.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get shift;

  /// No description provided for @escape.
  ///
  /// In en, this message translates to:
  /// **'Esc'**
  String get escape;

  /// No description provided for @enter.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get enter;

  /// No description provided for @symbolNamed.
  ///
  /// In en, this message translates to:
  /// **'Symbol {name}'**
  String symbolNamed(String name);

  /// No description provided for @symbolRing.
  ///
  /// In en, this message translates to:
  /// **'Symbol {name} in a circle'**
  String symbolRing(String name);

  /// No description provided for @symbolCorners.
  ///
  /// In en, this message translates to:
  /// **'Symbol {name} with corners'**
  String symbolCorners(String name);

  /// No description provided for @symbolDisc.
  ///
  /// In en, this message translates to:
  /// **'Symbol {name} on a disc'**
  String symbolDisc(String name);

  /// No description provided for @skeinCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about 1 skein} other{about {count} skeins}}'**
  String skeinCount(int count);

  /// No description provided for @photoDiffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Please check the colours'**
  String get photoDiffersTitle;

  /// No description provided for @photoDiffers.
  ///
  /// In en, this message translates to:
  /// **'This device reads the photo slightly differently from the one where Cstitch made the project. A few stitches may have another colour than before.'**
  String get photoDiffers;

  /// No description provided for @editFirst.
  ///
  /// In en, this message translates to:
  /// **'Go to Edit first. You can leave the pattern as it is.'**
  String get editFirst;

  /// No description provided for @website.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get website;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get sourceCode;

  /// No description provided for @adjustPhoto.
  ///
  /// In en, this message translates to:
  /// **'Adjust photo'**
  String get adjustPhoto;

  /// No description provided for @adjustPhotoButton.
  ///
  /// In en, this message translates to:
  /// **'Crop and adjust photo…'**
  String get adjustPhotoButton;

  /// No description provided for @adjustingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Adjusting the photo…'**
  String get adjustingPhoto;

  /// No description provided for @startOver.
  ///
  /// In en, this message translates to:
  /// **'Undo all adjustments'**
  String get startOver;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @turnLeft.
  ///
  /// In en, this message translates to:
  /// **'Turn left'**
  String get turnLeft;

  /// No description provided for @turnRight.
  ///
  /// In en, this message translates to:
  /// **'Turn right'**
  String get turnRight;

  /// No description provided for @cropShape.
  ///
  /// In en, this message translates to:
  /// **'Shape'**
  String get cropShape;

  /// No description provided for @anyShape.
  ///
  /// In en, this message translates to:
  /// **'Any shape'**
  String get anyShape;

  /// No description provided for @squareShape.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get squareShape;

  /// No description provided for @straighten.
  ///
  /// In en, this message translates to:
  /// **'Straighten'**
  String get straighten;

  /// No description provided for @contrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get contrast;

  /// No description provided for @newProjectQuestion.
  ///
  /// In en, this message translates to:
  /// **'Start a new project?'**
  String get newProjectQuestion;

  /// No description provided for @newProjectMessage.
  ///
  /// In en, this message translates to:
  /// **'Your versions and patterns were made from the photo as it is now. With an adjusted photo you start a new project, and this one stays as it is.'**
  String get newProjectMessage;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @colorStrength.
  ///
  /// In en, this message translates to:
  /// **'Colour strength'**
  String get colorStrength;

  /// No description provided for @widthInStitches.
  ///
  /// In en, this message translates to:
  /// **'Width in stitches'**
  String get widthInStitches;

  /// No description provided for @heightInStitches.
  ///
  /// In en, this message translates to:
  /// **'Height in stitches'**
  String get heightInStitches;

  /// No description provided for @largestSize.
  ///
  /// In en, this message translates to:
  /// **'This photo can be at most {size} stitches, one for each pixel.'**
  String largestSize(String size);

  /// No description provided for @tooManyStitches.
  ///
  /// In en, this message translates to:
  /// **'This is too many stitches for one pattern.'**
  String get tooManyStitches;

  /// No description provided for @outlinesAndEdges.
  ///
  /// In en, this message translates to:
  /// **'Outlines and edges'**
  String get outlinesAndEdges;

  /// No description provided for @outlinesAndEdgesMenu.
  ///
  /// In en, this message translates to:
  /// **'Outlines and edges…'**
  String get outlinesAndEdgesMenu;

  /// No description provided for @withOutlines.
  ///
  /// In en, this message translates to:
  /// **'outlines'**
  String get withOutlines;

  /// No description provided for @withEdges.
  ///
  /// In en, this message translates to:
  /// **'smooth edges'**
  String get withEdges;

  /// No description provided for @findOutlines.
  ///
  /// In en, this message translates to:
  /// **'Outlines in backstitch'**
  String get findOutlines;

  /// No description provided for @findOutlinesHint.
  ///
  /// In en, this message translates to:
  /// **'Thin dark lines become backstitch. Best for drawings, cartoons and logos.'**
  String get findOutlinesHint;

  /// No description provided for @smoothEdges.
  ///
  /// In en, this message translates to:
  /// **'Smoother slanted edges'**
  String get smoothEdges;

  /// No description provided for @smoothEdgesHint.
  ///
  /// In en, this message translates to:
  /// **'Uses three-quarter and quarter stitches. Some apps, such as Pattern Keeper, only track full stitches.'**
  String get smoothEdgesHint;

  /// No description provided for @fewer.
  ///
  /// In en, this message translates to:
  /// **'Fewer'**
  String get fewer;

  /// No description provided for @strengthOf.
  ///
  /// In en, this message translates to:
  /// **'{strength} of {strongest}'**
  String strengthOf(int strength, int strongest);

  /// No description provided for @withoutDetails.
  ///
  /// In en, this message translates to:
  /// **'Without'**
  String get withoutDetails;

  /// No description provided for @detailsExplained.
  ///
  /// In en, this message translates to:
  /// **'Finds details in the photo that full stitches can’t show. Turn each on or off to see the difference. You can still change everything by hand later.'**
  String get detailsExplained;

  /// No description provided for @detailsFound.
  ///
  /// In en, this message translates to:
  /// **'{lines, plural, =0{No backstitches} =1{1 backstitch} other{{lines} backstitches}}, {squares, plural, =0{no divided squares} =1{1 divided square} other{{squares} divided squares}}'**
  String detailsFound(int lines, int squares);

  /// No description provided for @fewPixels.
  ///
  /// In en, this message translates to:
  /// **'With this few pixels per stitch, not much can be found. Larger squares work better.'**
  String get fewPixels;

  /// No description provided for @tooFewPixels.
  ///
  /// In en, this message translates to:
  /// **'There are too few pixels per stitch to find anything. Go back and choose larger squares.'**
  String get tooFewPixels;

  /// No description provided for @removeConfetti.
  ///
  /// In en, this message translates to:
  /// **'Remove single stitches'**
  String get removeConfetti;

  /// No description provided for @removeConfettiMenu.
  ///
  /// In en, this message translates to:
  /// **'Remove single stitches…'**
  String get removeConfettiMenu;

  /// No description provided for @removeAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeAction;

  /// No description provided for @before.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get before;

  /// No description provided for @confettiExplained.
  ///
  /// In en, this message translates to:
  /// **'Stitches with no neighbour of the same colour, also called confetti, take a lot of work: each one needs its own start and finish. They get the most similar colour around them.'**
  String get confettiExplained;

  /// No description provided for @confettiUpTo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Only single stitches} other{Groups of up to {count} stitches}}'**
  String confettiUpTo(int count);

  /// No description provided for @keepDetails.
  ///
  /// In en, this message translates to:
  /// **'Keep details'**
  String get keepDetails;

  /// No description provided for @keepDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Leaves stitches that stand out, such as the light in an eye.'**
  String get keepDetailsHint;

  /// No description provided for @looking.
  ///
  /// In en, this message translates to:
  /// **'Looking…'**
  String get looking;

  /// No description provided for @stitchesChange.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stitch changes} other{{count} stitches change}}'**
  String stitchesChange(int count);

  /// No description provided for @blankCanvas.
  ///
  /// In en, this message translates to:
  /// **'Blank canvas'**
  String get blankCanvas;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @eraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get eraser;

  /// No description provided for @drawFirst.
  ///
  /// In en, this message translates to:
  /// **'Draw something first.'**
  String get drawFirst;

  /// No description provided for @openPicture.
  ///
  /// In en, this message translates to:
  /// **'Open a picture'**
  String get openPicture;

  /// No description provided for @toolSelect.
  ///
  /// In en, this message translates to:
  /// **'Select, copy and paste'**
  String get toolSelect;

  /// No description provided for @toolSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to select an area. Drag inside it to move the stitches.'**
  String get toolSelectHint;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @cut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get cut;

  /// No description provided for @paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get paste;

  /// No description provided for @mirror.
  ///
  /// In en, this message translates to:
  /// **'Mirror left and right'**
  String get mirror;

  /// No description provided for @flipOver.
  ///
  /// In en, this message translates to:
  /// **'Mirror top and bottom'**
  String get flipOver;

  /// No description provided for @clearArea.
  ///
  /// In en, this message translates to:
  /// **'Take out the stitches'**
  String get clearArea;

  /// No description provided for @place.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get place;

  /// No description provided for @placeHint.
  ///
  /// In en, this message translates to:
  /// **'Drag it to the right spot, then press Place.'**
  String get placeHint;

  /// No description provided for @textMenu.
  ///
  /// In en, this message translates to:
  /// **'Text…'**
  String get textMenu;

  /// No description provided for @addText.
  ///
  /// In en, this message translates to:
  /// **'Text in stitches'**
  String get addText;

  /// No description provided for @yourText.
  ///
  /// In en, this message translates to:
  /// **'Your text'**
  String get yourText;

  /// No description provided for @letterSize.
  ///
  /// In en, this message translates to:
  /// **'{height, plural, other{Capitals {height} stitches tall}}'**
  String letterSize(int height);

  /// No description provided for @cantStitch.
  ///
  /// In en, this message translates to:
  /// **'These characters can’t be stitched: {characters}'**
  String cantStitch(String characters);

  /// No description provided for @onlySelected.
  ///
  /// In en, this message translates to:
  /// **'Only the selected area changes.'**
  String get onlySelected;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select everything'**
  String get selectAll;

  /// No description provided for @deleteKey.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteKey;

  /// No description provided for @keyMovePiece.
  ///
  /// In en, this message translates to:
  /// **'Move what isn’t placed yet'**
  String get keyMovePiece;

  /// No description provided for @fullStitch.
  ///
  /// In en, this message translates to:
  /// **'Full stitch'**
  String get fullStitch;

  /// No description provided for @threeQuarterStitch.
  ///
  /// In en, this message translates to:
  /// **'Three-quarter stitch'**
  String get threeQuarterStitch;

  /// No description provided for @halfStitch.
  ///
  /// In en, this message translates to:
  /// **'Half stitch'**
  String get halfStitch;

  /// No description provided for @quarterStitch.
  ///
  /// In en, this message translates to:
  /// **'Quarter stitch'**
  String get quarterStitch;

  /// No description provided for @backstitch.
  ///
  /// In en, this message translates to:
  /// **'Backstitch'**
  String get backstitch;

  /// No description provided for @partHint.
  ///
  /// In en, this message translates to:
  /// **'Tap near a corner of a square: the stitch goes there. Or drag over several'**
  String get partHint;

  /// No description provided for @lineHint.
  ///
  /// In en, this message translates to:
  /// **'Drag from one corner of a square to another'**
  String get lineHint;

  /// No description provided for @eraseLineHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a line to remove it, or drag over several'**
  String get eraseLineHint;

  /// No description provided for @frenchKnot.
  ///
  /// In en, this message translates to:
  /// **'French knot'**
  String get frenchKnot;

  /// No description provided for @bead.
  ///
  /// In en, this message translates to:
  /// **'Bead'**
  String get bead;

  /// No description provided for @ornamentHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the middle, edge or corner of a square. Or drag to the right place and let go'**
  String get ornamentHint;

  /// No description provided for @eraseOrnamentHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a knot or bead to remove it, or drag over several'**
  String get eraseOrnamentHint;

  /// No description provided for @stitchNamed.
  ///
  /// In en, this message translates to:
  /// **'Stitch: {name}'**
  String stitchNamed(String name);

  /// No description provided for @knotCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 French knot} other{{count} French knots}}'**
  String knotCount(int count);

  /// No description provided for @beadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bead} other{{count} beads}}'**
  String beadCount(int count);

  /// No description provided for @knotsAndBeads.
  ///
  /// In en, this message translates to:
  /// **'French knots and beads'**
  String get knotsAndBeads;

  /// No description provided for @threadOrBeadColor.
  ///
  /// In en, this message translates to:
  /// **'Thread, or colour of the bead'**
  String get threadOrBeadColor;

  /// No description provided for @howMany.
  ///
  /// In en, this message translates to:
  /// **'How many'**
  String get howMany;

  /// No description provided for @length.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get length;

  /// No description provided for @squares.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 square} other{{count} squares}}'**
  String squares(int count);

  /// No description provided for @thread.
  ///
  /// In en, this message translates to:
  /// **'Thread'**
  String get thread;

  /// No description provided for @backstitchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 backstitch} other{{count} backstitches}}'**
  String backstitchCount(int count);

  /// No description provided for @highlightColor.
  ///
  /// In en, this message translates to:
  /// **'Highlight one colour'**
  String get highlightColor;

  /// No description provided for @highlightHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a stitch to highlight its colour.'**
  String get highlightHint;

  /// No description provided for @highlightUnused.
  ///
  /// In en, this message translates to:
  /// **'This colour isn’t in the pattern'**
  String get highlightUnused;

  /// No description provided for @fabricColor.
  ///
  /// In en, this message translates to:
  /// **'Fabric colour'**
  String get fabricColor;

  /// No description provided for @fabricColorMenu.
  ///
  /// In en, this message translates to:
  /// **'Fabric colour…'**
  String get fabricColorMenu;

  /// No description provided for @myThreads.
  ///
  /// In en, this message translates to:
  /// **'My threads'**
  String get myThreads;

  /// No description provided for @fromMyThreads.
  ///
  /// In en, this message translates to:
  /// **'my threads'**
  String get fromMyThreads;

  /// No description provided for @myThreadsHint.
  ///
  /// In en, this message translates to:
  /// **'Tick the threads you have. The number of skeins is optional.'**
  String get myThreadsHint;

  /// No description provided for @brand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get brand;

  /// No description provided for @onlyThoseIHave.
  ///
  /// In en, this message translates to:
  /// **'Only those I have'**
  String get onlyThoseIHave;

  /// No description provided for @onlyMyThreads.
  ///
  /// In en, this message translates to:
  /// **'Only my threads'**
  String get onlyMyThreads;

  /// No description provided for @haveThreads.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Mark the {brand} threads you have} =1{You have 1 {brand} thread} other{You have {count} {brand} threads}}'**
  String haveThreads(int count, String brand);

  /// No description provided for @useAllMine.
  ///
  /// In en, this message translates to:
  /// **'Use all my {brand} colours'**
  String useAllMine(String brand);

  /// No description provided for @myBrand.
  ///
  /// In en, this message translates to:
  /// **'My {brand}'**
  String myBrand(String brand);

  /// No description provided for @haveAll.
  ///
  /// In en, this message translates to:
  /// **'I have all {brand} threads'**
  String haveAll(String brand);

  /// No description provided for @clearThreads.
  ///
  /// In en, this message translates to:
  /// **'Clear my {brand} list…'**
  String clearThreads(String brand);

  /// No description provided for @clearThreadsQuestion.
  ///
  /// In en, this message translates to:
  /// **'Clear your {brand} list?'**
  String clearThreadsQuestion(String brand);

  /// No description provided for @clearThreadsMessage.
  ///
  /// In en, this message translates to:
  /// **'This can’t be undone. Your other brands stay as they are.'**
  String get clearThreadsMessage;

  /// No description provided for @saveThreads.
  ///
  /// In en, this message translates to:
  /// **'Save the list as a file…'**
  String get saveThreads;

  /// No description provided for @openThreads.
  ///
  /// In en, this message translates to:
  /// **'Open a list…'**
  String get openThreads;

  /// No description provided for @notThreads.
  ///
  /// In en, this message translates to:
  /// **'No threads that Bizzilla knows were found in this file. It needs a line for each thread, with the brand and the number, such as DMC,310.'**
  String get notThreads;

  /// No description provided for @addOrReplace.
  ///
  /// In en, this message translates to:
  /// **'Add the threads in this file to your list, or replace the whole list with them?'**
  String get addOrReplace;

  /// No description provided for @replaceMine.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replaceMine;

  /// No description provided for @addToMine.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addToMine;

  /// No description provided for @threadsRead.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thread was read.} other{{count} threads were read.}}'**
  String threadsRead(int count);

  /// No description provided for @threadsUnknown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 line has a thread that Bizzilla doesn’t know.} other{{count} lines have threads that Bizzilla doesn’t know.}}'**
  String threadsUnknown(int count);

  /// No description provided for @skeinsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Number of skeins not given'**
  String get skeinsUnknown;

  /// No description provided for @youHaveSkeins.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{you have 1} other{you have {count}}}'**
  String youHaveSkeins(int count);

  /// No description provided for @shoppingList.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get shoppingList;

  /// No description provided for @shoppingHint.
  ///
  /// In en, this message translates to:
  /// **'Tick a thread when you have enough of it. It then also goes on the list of your threads.'**
  String get shoppingHint;

  /// No description provided for @copyList.
  ///
  /// In en, this message translates to:
  /// **'Copy what is missing'**
  String get copyList;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @toBuy.
  ///
  /// In en, this message translates to:
  /// **'To buy'**
  String get toBuy;

  /// No description provided for @youHave.
  ///
  /// In en, this message translates to:
  /// **'You have these'**
  String get youHave;

  /// No description provided for @beads.
  ///
  /// In en, this message translates to:
  /// **'Beads'**
  String get beads;

  /// No description provided for @beadsLike.
  ///
  /// In en, this message translates to:
  /// **'A colour like {thread}'**
  String beadsLike(String thread);

  /// No description provided for @canvasSize.
  ///
  /// In en, this message translates to:
  /// **'Canvas size'**
  String get canvasSize;

  /// No description provided for @canvasSizeMenu.
  ///
  /// In en, this message translates to:
  /// **'Canvas size…'**
  String get canvasSizeMenu;

  /// No description provided for @canvasSizeHow.
  ///
  /// In en, this message translates to:
  /// **'How many stitches to add on each side. A number below 0 takes them away.'**
  String get canvasSizeHow;

  /// No description provided for @leftSide.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get leftSide;

  /// No description provided for @rightSide.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get rightSide;

  /// No description provided for @topSide.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get topSide;

  /// No description provided for @bottomSide.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get bottomSide;

  /// No description provided for @oneMore.
  ///
  /// In en, this message translates to:
  /// **'{side}: one more'**
  String oneMore(String side);

  /// No description provided for @oneLess.
  ///
  /// In en, this message translates to:
  /// **'{side}: one less'**
  String oneLess(String side);

  /// No description provided for @trimFabric.
  ///
  /// In en, this message translates to:
  /// **'Trim bare fabric'**
  String get trimFabric;

  /// No description provided for @cutsOff.
  ///
  /// In en, this message translates to:
  /// **'Cuts off {what}.'**
  String cutsOff(String what);

  /// No description provided for @cutsNothing.
  ///
  /// In en, this message translates to:
  /// **'No stitches are cut off.'**
  String get cutsNothing;

  /// No description provided for @canvasLimits.
  ///
  /// In en, this message translates to:
  /// **'Each side can have from 1 to {max} stitches, and part of the pattern must stay.'**
  String canvasLimits(String max);

  /// No description provided for @changeSize.
  ///
  /// In en, this message translates to:
  /// **'Change size'**
  String get changeSize;

  /// No description provided for @cutAndChange.
  ///
  /// In en, this message translates to:
  /// **'Cut off and change'**
  String get cutAndChange;

  /// No description provided for @antiqueWhite.
  ///
  /// In en, this message translates to:
  /// **'Antique white'**
  String get antiqueWhite;

  /// No description provided for @cream.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get cream;

  /// No description provided for @beige.
  ///
  /// In en, this message translates to:
  /// **'Beige'**
  String get beige;

  /// No description provided for @lightPink.
  ///
  /// In en, this message translates to:
  /// **'Light pink'**
  String get lightPink;

  /// No description provided for @lightBlue.
  ///
  /// In en, this message translates to:
  /// **'Light blue'**
  String get lightBlue;

  /// No description provided for @lightGreen.
  ///
  /// In en, this message translates to:
  /// **'Light green'**
  String get lightGreen;

  /// No description provided for @darkGreen.
  ///
  /// In en, this message translates to:
  /// **'Dark green'**
  String get darkGreen;

  /// No description provided for @navy.
  ///
  /// In en, this message translates to:
  /// **'Navy'**
  String get navy;

  /// No description provided for @symmetryNamed.
  ///
  /// In en, this message translates to:
  /// **'Symmetry: {way}'**
  String symmetryNamed(String way);

  /// No description provided for @mirrorOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get mirrorOff;

  /// No description provided for @mirrorSides.
  ///
  /// In en, this message translates to:
  /// **'Left and right'**
  String get mirrorSides;

  /// No description provided for @mirrorTopAndBottom.
  ///
  /// In en, this message translates to:
  /// **'Top and bottom'**
  String get mirrorTopAndBottom;

  /// No description provided for @mirrorBoth.
  ///
  /// In en, this message translates to:
  /// **'Both ways'**
  String get mirrorBoth;

  /// No description provided for @moveMiddle.
  ///
  /// In en, this message translates to:
  /// **'Move the middle'**
  String get moveMiddle;

  /// No description provided for @resetMiddle.
  ///
  /// In en, this message translates to:
  /// **'Middle of the pattern'**
  String get resetMiddle;

  /// No description provided for @middleHint.
  ///
  /// In en, this message translates to:
  /// **'Tap or drag to where the middle should be'**
  String get middleHint;

  /// No description provided for @shapeFree.
  ///
  /// In en, this message translates to:
  /// **'Freehand'**
  String get shapeFree;

  /// No description provided for @shapeLine.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get shapeLine;

  /// No description provided for @shapeRectangle.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get shapeRectangle;

  /// No description provided for @shapeFilledRectangle.
  ///
  /// In en, this message translates to:
  /// **'Filled rectangle'**
  String get shapeFilledRectangle;

  /// No description provided for @shapeOval.
  ///
  /// In en, this message translates to:
  /// **'Circle or oval'**
  String get shapeOval;

  /// No description provided for @shapeFilledOval.
  ///
  /// In en, this message translates to:
  /// **'Filled circle or oval'**
  String get shapeFilledOval;

  /// No description provided for @shapeNamed.
  ///
  /// In en, this message translates to:
  /// **'Shape: {shape}'**
  String shapeNamed(String shape);

  /// No description provided for @shapeHint.
  ///
  /// In en, this message translates to:
  /// **'Drag from one end or corner to the other'**
  String get shapeHint;

  /// No description provided for @keyEven.
  ///
  /// In en, this message translates to:
  /// **'While drawing a shape: straight line, square or circle'**
  String get keyEven;

  /// No description provided for @motifs.
  ///
  /// In en, this message translates to:
  /// **'Motifs and borders'**
  String get motifs;

  /// No description provided for @motifsMenu.
  ///
  /// In en, this message translates to:
  /// **'Motifs and borders…'**
  String get motifsMenu;

  /// No description provided for @insert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get insert;

  /// No description provided for @motifsHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a motif to put it in your pattern, once or as a border.'**
  String get motifsHint;

  /// No description provided for @selectFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a motif to put it in your pattern, once or as a border. To save one of your own, first select it in the pattern.'**
  String get selectFirst;

  /// No description provided for @saveSelection.
  ///
  /// In en, this message translates to:
  /// **'Save the selection…'**
  String get saveSelection;

  /// No description provided for @openMotif.
  ///
  /// In en, this message translates to:
  /// **'Open a file…'**
  String get openMotif;

  /// No description provided for @saveMotif.
  ///
  /// In en, this message translates to:
  /// **'Save as a motif'**
  String get saveMotif;

  /// No description provided for @newMotif.
  ///
  /// In en, this message translates to:
  /// **'My motif'**
  String get newMotif;

  /// No description provided for @motifSaved.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is in your motifs.'**
  String motifSaved(String name);

  /// No description provided for @renameMotif.
  ///
  /// In en, this message translates to:
  /// **'Rename the motif'**
  String get renameMotif;

  /// No description provided for @deleteMotifMessage.
  ///
  /// In en, this message translates to:
  /// **'Patterns that use this motif stay as they are.'**
  String get deleteMotifMessage;

  /// No description provided for @motifDeleted.
  ///
  /// In en, this message translates to:
  /// **'The motif is deleted.'**
  String get motifDeleted;

  /// No description provided for @moreFor.
  ///
  /// In en, this message translates to:
  /// **'More for {name}'**
  String moreFor(String name);

  /// No description provided for @saveAsFile.
  ///
  /// In en, this message translates to:
  /// **'Save as a file…'**
  String get saveAsFile;

  /// No description provided for @notAMotif.
  ///
  /// In en, this message translates to:
  /// **'Bizzilla can’t find any stitches in this file. Motifs are OXS files, from Bizzilla or another program.'**
  String get notAMotif;

  /// No description provided for @yourMotifs.
  ///
  /// In en, this message translates to:
  /// **'Your motifs'**
  String get yourMotifs;

  /// No description provided for @noMotifs.
  ///
  /// In en, this message translates to:
  /// **'You haven’t saved any motifs yet. Those you save are here in every project.'**
  String get noMotifs;

  /// No description provided for @motifsIncluded.
  ///
  /// In en, this message translates to:
  /// **'Motifs from Bizzilla'**
  String get motifsIncluded;

  /// No description provided for @bordersIncluded.
  ///
  /// In en, this message translates to:
  /// **'Borders from Bizzilla'**
  String get bordersIncluded;

  /// No description provided for @motifOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get motifOnce;

  /// No description provided for @motifAround.
  ///
  /// In en, this message translates to:
  /// **'As a border'**
  String get motifAround;

  /// No description provided for @aroundPattern.
  ///
  /// In en, this message translates to:
  /// **'Around the whole pattern. To put it around a part, first select that.'**
  String get aroundPattern;

  /// No description provided for @aroundSelection.
  ///
  /// In en, this message translates to:
  /// **'Around the selected area, on the inside'**
  String get aroundSelection;

  /// No description provided for @motifGap.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No room between the motifs} =1{At least 1 square between the motifs} other{At least {count} squares between the motifs}}'**
  String motifGap(int count);

  /// No description provided for @borderMargin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Right at the edge} =1{1 square from the edge} other{{count} squares from the edge}}'**
  String borderMargin(int count);

  /// No description provided for @turnAlong.
  ///
  /// In en, this message translates to:
  /// **'Turn along the sides'**
  String get turnAlong;

  /// No description provided for @inCorners.
  ///
  /// In en, this message translates to:
  /// **'One in each corner'**
  String get inCorners;

  /// No description provided for @noRoomForBorder.
  ///
  /// In en, this message translates to:
  /// **'There’s no room for this border. Move it closer to the edge, or use a smaller motif.'**
  String get noRoomForBorder;

  /// No description provided for @motifHeart.
  ///
  /// In en, this message translates to:
  /// **'Heart'**
  String get motifHeart;

  /// No description provided for @motifStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get motifStar;

  /// No description provided for @motifSnowflake.
  ///
  /// In en, this message translates to:
  /// **'Snowflake'**
  String get motifSnowflake;

  /// No description provided for @motifFlower.
  ///
  /// In en, this message translates to:
  /// **'Flower'**
  String get motifFlower;

  /// No description provided for @motifTulip.
  ///
  /// In en, this message translates to:
  /// **'Tulip'**
  String get motifTulip;

  /// No description provided for @motifButterfly.
  ///
  /// In en, this message translates to:
  /// **'Butterfly'**
  String get motifButterfly;

  /// No description provided for @motifTree.
  ///
  /// In en, this message translates to:
  /// **'Christmas tree'**
  String get motifTree;

  /// No description provided for @motifHouse.
  ///
  /// In en, this message translates to:
  /// **'House'**
  String get motifHouse;

  /// No description provided for @motifBird.
  ///
  /// In en, this message translates to:
  /// **'Bird'**
  String get motifBird;

  /// No description provided for @motifZigzag.
  ///
  /// In en, this message translates to:
  /// **'Zigzag'**
  String get motifZigzag;

  /// No description provided for @motifWaves.
  ///
  /// In en, this message translates to:
  /// **'Waves'**
  String get motifWaves;

  /// No description provided for @motifDiamonds.
  ///
  /// In en, this message translates to:
  /// **'Diamonds'**
  String get motifDiamonds;

  /// No description provided for @motifGreekKey.
  ///
  /// In en, this message translates to:
  /// **'Greek key'**
  String get motifGreekKey;

  /// No description provided for @motifVine.
  ///
  /// In en, this message translates to:
  /// **'Vine'**
  String get motifVine;

  /// No description provided for @motifHeartRow.
  ///
  /// In en, this message translates to:
  /// **'Hearts'**
  String get motifHeartRow;

  /// No description provided for @motifChecks.
  ///
  /// In en, this message translates to:
  /// **'Checks'**
  String get motifChecks;

  /// No description provided for @letters.
  ///
  /// In en, this message translates to:
  /// **'Letters'**
  String get letters;

  /// No description provided for @lettersStitched.
  ///
  /// In en, this message translates to:
  /// **'Cross stitch'**
  String get lettersStitched;

  /// No description provided for @lettersBackstitch.
  ///
  /// In en, this message translates to:
  /// **'Backstitch (small text)'**
  String get lettersBackstitch;

  /// No description provided for @lettersFont.
  ///
  /// In en, this message translates to:
  /// **'A font'**
  String get lettersFont;

  /// No description provided for @chooseFont.
  ///
  /// In en, this message translates to:
  /// **'Choose a font'**
  String get chooseFont;

  /// No description provided for @nameOfFont.
  ///
  /// In en, this message translates to:
  /// **'Name of the font'**
  String get nameOfFont;

  /// No description provided for @addFont.
  ///
  /// In en, this message translates to:
  /// **'Add a font file…'**
  String get addFont;

  /// No description provided for @removeFont.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removeFont(String name);

  /// No description provided for @fontRemoved.
  ///
  /// In en, this message translates to:
  /// **'The font is removed from Bizzilla.'**
  String get fontRemoved;

  /// No description provided for @notAFont.
  ///
  /// In en, this message translates to:
  /// **'Bizzilla can’t use this file. It needs a font (.ttf or .otf) with an alphabet.'**
  String get notAFont;

  /// No description provided for @notInFont.
  ///
  /// In en, this message translates to:
  /// **'This font doesn’t have these characters, so they may look different: {characters}'**
  String notInFont(String characters);

  /// No description provided for @textTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This text is too large for a pattern.'**
  String get textTooLarge;

  /// No description provided for @lineThickness.
  ///
  /// In en, this message translates to:
  /// **'Thickness of the lines: {value}'**
  String lineThickness(String value);

  /// No description provided for @smaller.
  ///
  /// In en, this message translates to:
  /// **'Smaller letters'**
  String get smaller;

  /// No description provided for @larger.
  ///
  /// In en, this message translates to:
  /// **'Larger letters'**
  String get larger;

  /// No description provided for @blendCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 blend} other{{count} blends}}'**
  String blendCount(int count);

  /// No description provided for @blendsUpTo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No blended threads} =1{Up to 1 blend of two threads} other{Up to {count} blends of two threads}}'**
  String blendsUpTo(int count);

  /// No description provided for @blendsHint.
  ///
  /// In en, this message translates to:
  /// **'One strand each of two of the chosen threads, for shades in between. More work to stitch, but no extra threads to buy.'**
  String get blendsHint;

  /// No description provided for @fromBlend.
  ///
  /// In en, this message translates to:
  /// **'A blend of two threads'**
  String get fromBlend;

  /// No description provided for @blendHint.
  ///
  /// In en, this message translates to:
  /// **'One strand of each. Similar threads look best together.'**
  String get blendHint;

  /// No description provided for @firstThread.
  ///
  /// In en, this message translates to:
  /// **'First thread'**
  String get firstThread;

  /// No description provided for @secondThread.
  ///
  /// In en, this message translates to:
  /// **'Second thread'**
  String get secondThread;

  /// No description provided for @skeinsOfEach.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about 1 skein of each} other{about {count} skeins of each}}'**
  String skeinsOfEach(int count);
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
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
