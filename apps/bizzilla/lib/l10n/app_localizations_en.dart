// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get undo => 'Undo';

  @override
  String get redo => 'Redo';

  @override
  String get open => 'Open';

  @override
  String get more => 'More';

  @override
  String get clear => 'Clear';

  @override
  String get remove => 'Remove';

  @override
  String get replace => 'Replace';

  @override
  String get refresh => 'Refresh';

  @override
  String get name => 'Name';

  @override
  String get width => 'Width';

  @override
  String get height => 'Height';

  @override
  String get photo => 'Photo';

  @override
  String get yourPhoto => 'Your photo';

  @override
  String get decimalPoint => '.';

  @override
  String get tagline => 'Turn your photos into cross stitch patterns';

  @override
  String get newFromPhoto => 'New from a photo';

  @override
  String get openProject => 'Open a project';

  @override
  String get unsavedWork => 'Unsaved work';

  @override
  String get neverSaved => 'Project that was never saved';

  @override
  String lastChanged(String when) {
    return 'Last changed $when';
  }

  @override
  String get deleteUnsaved => 'Delete the unsaved work';

  @override
  String get deleteUnsavedQuestion => 'Delete the unsaved work?';

  @override
  String get deleteUnsavedAll =>
      'This project was never saved, so all of it will be lost.';

  @override
  String get deleteUnsavedPart =>
      'The project itself stays as it was last saved.';

  @override
  String get yourProjects => 'Your projects';

  @override
  String get recentProjects => 'Recent projects';

  @override
  String get noProjects => 'Projects appear here once you save them.';

  @override
  String deleteNamed(String title) {
    return 'Delete $title';
  }

  @override
  String get removeFromList => 'Remove from this list';

  @override
  String deleteProjectQuestion(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get deleteProjectMessage =>
      'This deletes the project from this device. Copies elsewhere stay.';

  @override
  String get notDeleted => 'The project isn’t deleted';

  @override
  String about(String app) {
    return 'About $app';
  }

  @override
  String get legalese =>
      '© 2026 Leitex and contributors\nFree software under the GNU GPL, version 3 or later. It comes with no warranty.';

  @override
  String credits(String app) {
    return 'A modern remake of Cstitch by Tom Klein, with contributions by Simon Norberg and Michele Marino. $app is a separate project and is not endorsed by them.';
  }

  @override
  String get language => 'Language';

  @override
  String get systemLanguage => 'Same as this device';

  @override
  String get help => 'Help';

  @override
  String get stageColors => 'Colours';

  @override
  String get stageCompare => 'Compare';

  @override
  String get stageEdit => 'Edit';

  @override
  String get stagePattern => 'Pattern';

  @override
  String get autosaveFailed =>
      'The automatic copy couldn’t be written. Please save the project yourself.';

  @override
  String get saveChangesQuestion => 'Save the changes?';

  @override
  String hasUnsavedChanges(String title) {
    return '“$title” has changes that aren’t saved.';
  }

  @override
  String get dontSave => 'Don’t save';

  @override
  String get renameProject => 'Rename the project';

  @override
  String get rename => 'Rename';

  @override
  String get renameMenu => 'Rename…';

  @override
  String get saveAs => 'Save as…';

  @override
  String get saveCopy => 'Save a copy…';

  @override
  String get information => 'Information';

  @override
  String get savePictureMenu => 'Save this picture…';

  @override
  String infoFile(String name) {
    return 'File: $name';
  }

  @override
  String infoSize(int width, int height) {
    return 'Photo: $width × $height pixels';
  }

  @override
  String infoColors(int count) {
    return 'Colours in the photo: $count';
  }

  @override
  String infoFileSize(String size) {
    return 'File size: $size';
  }

  @override
  String titleNotSaved(String title) {
    return '$title, not saved';
  }

  @override
  String get myPattern => 'My pattern';

  @override
  String get openingProject => 'Opening the project';

  @override
  String get thereIsUnsavedWork => 'There is unsaved work';

  @override
  String get backupHasUnsaved =>
      'This project has changes on this device that were never saved. Open and save them first, or delete them on the start screen.';

  @override
  String get gettingBackup => 'Getting the backup';

  @override
  String get notAPhoto => 'This file isn’t a photo that can be opened.';

  @override
  String get notAProject =>
      'This file isn’t a Bizzilla or Cstitch project or an OXS pattern, or it is damaged.';

  @override
  String get patternTooLarge => 'This pattern is too large to open.';

  @override
  String get leftOutTitle => 'Some things can’t be shown';

  @override
  String leftOutMessage(String list) {
    return 'Bizzilla opened the pattern, but can’t show everything in it the way it was:\n\n$list\n\nThe original file stays as it is.';
  }

  @override
  String leftOutOther(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other special stitches or decorations',
      one: '1 other special stitch or decoration',
    );
    return '$_temp0';
  }

  @override
  String leftOutOutside(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stitches outside the pattern',
      one: '1 stitch outside the pattern',
    );
    return '$_temp0';
  }

  @override
  String leftOutNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes on the pattern',
      one: '1 note on the pattern',
    );
    return '$_temp0';
  }

  @override
  String leftOutMarks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marks on stitches that are done',
      one: '1 mark on a stitch that’s done',
    );
    return '$_temp0';
  }

  @override
  String leftOutAsBackstitch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count daisy stitches or long beads, now shown as backstitch',
      one: '1 daisy stitch or long bead, now shown as backstitch',
    );
    return '$_temp0';
  }

  @override
  String get continueQuestion => 'Continue where you left off?';

  @override
  String get continueMessage =>
      'There are changes to this project that were never saved. You can continue with them, or open the project as it was saved.';

  @override
  String get continueWithChanges => 'Continue with the changes';

  @override
  String get openAsSaved => 'Open as saved';

  @override
  String get cantOpen => 'The file can’t be opened';

  @override
  String get newerFormat =>
      'This project was made with a newer version. Please update the app.';

  @override
  String cantRead(String reason) {
    return 'The file can’t be read. $reason';
  }

  @override
  String get saveProject => 'Save the project';

  @override
  String get copySaved => 'Copy saved';

  @override
  String get saved => 'Saved';

  @override
  String get notSaved => 'The file isn’t saved';

  @override
  String cantWrite(String reason) {
    return 'The file can’t be written. Is there enough space, and are you allowed to save there? $reason';
  }

  @override
  String get didntWork => 'That didn’t work';

  @override
  String brandThreads(String brand) {
    return '$brand threads';
  }

  @override
  String useAllColors(String brand) {
    return 'Use all $brand colours';
  }

  @override
  String get colorsToUse => 'Colours to use';

  @override
  String get numberOfColors => 'Number of colours';

  @override
  String numberUpTo(String max) {
    return 'Enter a number up to $max';
  }

  @override
  String get classic => 'Classic';

  @override
  String get natural => 'Natural';

  @override
  String get classicHint => 'Matches colours the way Cstitch does.';

  @override
  String get naturalHint => 'Matches colours the way the eye sees them.';

  @override
  String get create => 'Create';

  @override
  String get choosingColors => 'Choosing the colours';

  @override
  String get pickHint =>
      'To make sure a colour is used, tap it in the photo. It’s added to the number above.';

  @override
  String pickedColors(int count) {
    return 'Colours you picked ($count)';
  }

  @override
  String allBrandColors(String brand) {
    return 'all $brand colours';
  }

  @override
  String colorCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colours',
      one: '1 colour',
    );
    return '$_temp0';
  }

  @override
  String brandColorCount(int count, String brand) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count $brand colours',
      one: '1 $brand colour',
    );
    return '$_temp0';
  }

  @override
  String stitchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stitches',
      one: '1 stitch',
    );
    return '$_temp0';
  }

  @override
  String sizeInStitches(String size) {
    return '$size stitches';
  }

  @override
  String get cantShow => 'This version can’t be shown.';

  @override
  String get deleteVersionQuestion => 'Delete this version?';

  @override
  String deleteColorsMessage(String label) {
    return '“$label” will be deleted. Patterns made from it stay.';
  }

  @override
  String deletePatternMessage(String label) {
    return '“$label” will be deleted, with any changes you made to it.';
  }

  @override
  String get hideLeft => 'Hide the left side';

  @override
  String get showLeft => 'Show the left side';

  @override
  String get swapSides => 'Swap sides';

  @override
  String get moveSeparately => 'Move sides separately';

  @override
  String get moveTogether => 'Move sides together';

  @override
  String holdToSee(String label) {
    return 'Hold to see: $label';
  }

  @override
  String get chooseComparison => 'Choose what to compare with';

  @override
  String get showAll => 'Show all';

  @override
  String get deleteVersion => 'Delete this version';

  @override
  String get makingPattern => 'Making the pattern';

  @override
  String get colorsFirst =>
      'Go to Colours first, to choose the colours to use.';

  @override
  String patternFrom(String label) {
    return 'Pattern from $label';
  }

  @override
  String stitchesAndSize(String stitches, String size) {
    return '$stitches stitches, $size';
  }

  @override
  String get photoTooSmall => 'The photo is too small for squares of this size';

  @override
  String get smallerSquares => 'Smaller squares';

  @override
  String get largerSquares => 'Larger squares';

  @override
  String pixelsPerStitch(String size) {
    return '$size px per stitch';
  }

  @override
  String get sizeCalculator => 'Finished size';

  @override
  String get median => 'Median';

  @override
  String get medianHint => 'Use the colour nearest to the whole square';

  @override
  String get mostCommon => 'Most common';

  @override
  String get mostCommonHint => 'Use the colour that covers most of the square';

  @override
  String get makePattern => 'Make pattern';

  @override
  String get patternFirst => 'Make a pattern under Compare first.';

  @override
  String sizeResult(String stitches, String size, String pixels) {
    return '$stitches stitches\n$size when finished\n$pixels px of the photo per stitch';
  }

  @override
  String get useThisSize => 'Use this size';

  @override
  String get inches => 'Inches';

  @override
  String get inch => 'inch';

  @override
  String get inchSymbol => 'in';

  @override
  String get fabric => 'Fabric';

  @override
  String stitchesPer(String count, String unit) {
    return '$count stitches per $unit';
  }

  @override
  String stitchesPerUnit(String unit) {
    return 'Stitches per $unit';
  }

  @override
  String get otherFabric => 'Other…';

  @override
  String get useThisFabric => 'Use this fabric';

  @override
  String sizeOnFabric(String size, String count, String unit) {
    return '$size on fabric with $count stitches per $unit';
  }

  @override
  String get toolMove => 'Move';

  @override
  String get toolMoveHint =>
      'Drag to move, and use two fingers or the wheel to zoom';

  @override
  String get toolDraw => 'Draw';

  @override
  String get toolDrawHint => 'Drag over squares to colour them';

  @override
  String get toolFill => 'Fill';

  @override
  String get toolFillHint => 'Tap an area to give all of it the colour';

  @override
  String get toolReplaceHint =>
      'Tap a colour to replace it in the whole pattern';

  @override
  String get toolDetail => 'Detail';

  @override
  String get toolDetailHint =>
      'Mark squares, then recolour them from the photo';

  @override
  String get colorToUse => 'Colour to use';

  @override
  String replaceNamed(String color) {
    return 'Replace $color';
  }

  @override
  String get gridColor => 'Grid colour';

  @override
  String get gridColorMenu => 'Grid colour…';

  @override
  String get alreadyBest => 'These squares already fit the photo best';

  @override
  String get patternOptions => 'Pattern options';

  @override
  String get showGrid => 'Show the grid';

  @override
  String get replaceRareMenu => 'Replace rare colours…';

  @override
  String get holdForPhoto => 'Hold to see the photo';

  @override
  String get hidePhoto => 'Hide the photo';

  @override
  String get showPhoto => 'Show the photo';

  @override
  String get anyThread => 'Any thread';

  @override
  String brandOnly(String brand) {
    return '$brand only';
  }

  @override
  String get fewerColors => 'Fewer colours';

  @override
  String get moreColors => 'More colours';

  @override
  String get eraseMarks => 'Erase marks';

  @override
  String get addDetail => 'Add detail';

  @override
  String get replaceThisColor => 'Replace this colour';

  @override
  String get black => 'Black';

  @override
  String get grey => 'Grey';

  @override
  String get white => 'White';

  @override
  String get red => 'Red';

  @override
  String get yellow => 'Yellow';

  @override
  String get green => 'Green';

  @override
  String get blue => 'Blue';

  @override
  String get pink => 'Pink';

  @override
  String get replaceRare => 'Replace rare colours';

  @override
  String rareUpTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Colours with $count or fewer stitches',
      one: 'Colours with only 1 stitch',
    );
    return '$_temp0';
  }

  @override
  String replaceSome(int chosen, int total) {
    return 'Replace $chosen of $total';
  }

  @override
  String get nothingToReplace => 'There is nothing to replace.';

  @override
  String becomes(String stitches, String color) {
    return '$stitches, becomes $color';
  }

  @override
  String get fromSquare => 'This square in the photo';

  @override
  String get fromPattern => 'This pattern';

  @override
  String get fromPicture => 'A picture';

  @override
  String get fromFree => 'Any colour';

  @override
  String get chooseFrom => 'Choose from';

  @override
  String get now => 'Now';

  @override
  String get use => 'Use';

  @override
  String get numberOrName => 'Number or name';

  @override
  String get byNumber => 'By number';

  @override
  String get nothingFound => 'Nothing found.';

  @override
  String get pictureToChoose => 'Picture to choose a colour from';

  @override
  String get tapTheColor => 'Tap the colour you want.';

  @override
  String get anotherPicture => 'Another picture…';

  @override
  String get hue => 'Hue';

  @override
  String get saturation => 'Saturation';

  @override
  String get brightness => 'Brightness';

  @override
  String get colorNumber => 'Colour number';

  @override
  String get viewSymbols => 'Symbols';

  @override
  String get viewBoth => 'Both';

  @override
  String get tooManyColors => 'Too many colours';

  @override
  String tooManyColorsMessage(int count) {
    return 'There are $count symbols, and this pattern has more colours than that. Use “Replace rare colours” under Edit first.';
  }

  @override
  String get deleteFinishedQuestion => 'Delete this pattern?';

  @override
  String get deleteFinishedMessage =>
      'This removes its symbols. The stitches stay under Edit, so you can make a pattern from them again.';

  @override
  String get exportPattern => 'Export the pattern';

  @override
  String get pdfDetails => 'To print, or to use in apps such as Pattern Keeper';

  @override
  String get oxsDetails => 'For other cross stitch programs and apps';

  @override
  String get onePixel => 'One pixel for each stitch';

  @override
  String get exportNote =>
      'These files hold only the finished pattern. Your project keeps the photo, all versions and the undo steps.';

  @override
  String get showOverview => 'Show the overview';

  @override
  String get fabricMenu => 'Fabric…';

  @override
  String get deleteMenu => 'Delete…';

  @override
  String get outdated =>
      'The stitches have changed since you made this pattern.';

  @override
  String get keepBoth => 'Keep both';

  @override
  String get update => 'Update';

  @override
  String get makeThePattern => 'Make the pattern';

  @override
  String get zoomToSymbols => 'Zoom in to the symbols';

  @override
  String get threads => 'Threads';

  @override
  String get exportMenu => 'Export…';

  @override
  String get onlyUnused => 'Only unused symbols';

  @override
  String get symbolsSwap => 'A symbol that is in use changes places';

  @override
  String get unused => 'Unused';

  @override
  String get overview => 'Overview';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get actualSize => 'Actual size';

  @override
  String get makingPdf => 'Making the PDF';

  @override
  String get saveAsPdf => 'Save as PDF';

  @override
  String get pdfIntro =>
      'For printing, and for apps that follow your progress, such as Pattern Keeper.';

  @override
  String get title => 'Title';

  @override
  String get patternByLabel => 'Pattern by';

  @override
  String get photoByLabel => 'Photo by';

  @override
  String get licenceOrNotes => 'Licence or notes';

  @override
  String get insertLicence => 'Insert a licence';

  @override
  String get paper => 'Paper';

  @override
  String get direction => 'Direction';

  @override
  String get chart => 'Chart';

  @override
  String get portrait => 'Portrait';

  @override
  String get landscape => 'Landscape';

  @override
  String get fewestPages => 'Fewest pages';

  @override
  String get symbolsOnly => 'Symbols only';

  @override
  String get coloredEdges => 'Coloured edges';

  @override
  String get colorsBehind => 'Colours behind the symbols';

  @override
  String acrossPage(int count, String size) {
    return 'Stitches across a page: $count (symbols of $size mm)';
  }

  @override
  String thickLines(int count) {
    return 'Thick line after every $count stitches';
  }

  @override
  String get includePhoto => 'Include the photo';

  @override
  String get includeMap => 'Include a map of the pages';

  @override
  String get warnWide =>
      'Pattern Keeper may not read pages with 100 or more stitches across.';

  @override
  String get warnLandscape => 'Pattern Keeper works best with portrait pages.';

  @override
  String get warnLarge =>
      'Some apps can’t read patterns with more than 999 stitches on a side.';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get saveMenu => 'Save…';

  @override
  String get allRights => 'All rights reserved';

  @override
  String get allRightsText => 'All rights reserved.';

  @override
  String get personalUse => 'Personal use only';

  @override
  String get personalUseText =>
      'You may stitch this pattern for yourself or as a gift. Please don’t sell or share the pattern.';

  @override
  String get noRights => 'CC0 1.0 (no rights reserved)';

  @override
  String pageOf(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String patternBy(String name) {
    return 'Pattern by $name';
  }

  @override
  String photoBy(String name) {
    return 'Photo by $name';
  }

  @override
  String get finishedPicture => 'Finished picture';

  @override
  String squaresAndStitches(int width, int height, String stitches) {
    return '$width × $height squares, $stitches';
  }

  @override
  String get threadsContinued => 'Threads, continued';

  @override
  String get pages => 'Pages';

  @override
  String partOfChart(
    int firstColumn,
    int lastColumn,
    int firstRow,
    int lastRow,
  ) {
    return 'columns $firstColumn–$lastColumn, rows $firstRow–$lastRow';
  }

  @override
  String similarTo(String thread) {
    return 'Similar to $thread';
  }

  @override
  String get backup => 'Backup';

  @override
  String get notConnected => 'Not connected';

  @override
  String get disconnectQuestion => 'Disconnect Google Drive?';

  @override
  String get disconnectMessage =>
      'New changes will no longer be backed up. The backups you have stay in your Google Drive.';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get backupTitle =>
      'Keep a copy of your projects in your own Google Drive';

  @override
  String get backupIntro =>
      'Each time you save a project, Bizzilla also saves it in a folder named Bizzilla in your Google Drive. You can open it again on this or another device.\n\nBizzilla can only see files that it made itself, and nobody else gets your projects.\n\nA project holds your photo, without its GPS location. Keep that in mind if you share the folder.';

  @override
  String get allowAccess =>
      'Choose your Google account and allow access to continue.';

  @override
  String get connectDrive => 'Connect Google Drive';

  @override
  String get backingUp => 'Backing up…';

  @override
  String waitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects are waiting for their backup',
      one: '1 project is waiting for its backup',
    );
    return '$_temp0';
  }

  @override
  String get backedUp => 'New saves are backed up by themselves';

  @override
  String get backUpNow => 'Back up now';

  @override
  String get yourBackups => 'Your backups';

  @override
  String get noBackups => 'There are none yet.';

  @override
  String lastBackup(String when) {
    return 'Last backup $when';
  }

  @override
  String get openCopy => 'Open a copy';

  @override
  String get driveSignedOut =>
      'Google Drive is no longer connected. Connect it again.';

  @override
  String get backupDamaged =>
      'This backup is damaged or was changed in Google Drive.';

  @override
  String get driveNoAddress => 'Google Drive gave no address.';

  @override
  String get driveIncomplete => 'Google Drive didn’t store the whole file.';

  @override
  String get driveUnreachable =>
      'Google Drive can’t be reached. Check your internet connection.';

  @override
  String get driveFull => 'Your Google Drive is full.';

  @override
  String get driveApiOff => 'The Google Drive API is turned off for this app.';

  @override
  String get driveNoAccess =>
      'Bizzilla has no access to Google Drive. Disconnect, connect again and allow it.';

  @override
  String get driveFileGone => 'This file is no longer in Google Drive.';

  @override
  String driveError(int status) {
    return 'Google returned an error ($status). Try again later.';
  }

  @override
  String get addAccount =>
      'Add a Google account in the settings of your device first.';

  @override
  String signInFailed(String details) {
    return 'Could not sign in with Google. Check your internet connection and try again. ($details)';
  }

  @override
  String get noBrowser => 'Could not open the browser.';

  @override
  String get accessNotGiven =>
      'Bizzilla did not get access to Google Drive. Connect again and allow it.';

  @override
  String get almostDone => 'Almost done';

  @override
  String get closePage => 'You can close this page and go back to Bizzilla.';

  @override
  String signInError(int status) {
    return 'Google returned an error ($status) while signing in. Try again later.';
  }

  @override
  String cantBackUpDamaged(String title) {
    return '“$title” can’t be read, so it isn’t backed up.';
  }

  @override
  String cantBackUpFile(String title, String reason) {
    return '“$title” can’t be opened, so it isn’t backed up. $reason';
  }

  @override
  String get zoomWidth => 'Fit the width';

  @override
  String get zoomHeight => 'Fit the height';

  @override
  String infoShown(String label) {
    return 'On screen: $label';
  }

  @override
  String get sharePicture => 'Picture';

  @override
  String get sharePictureDetails => 'PNG, to look at or share';

  @override
  String get smallPicture => 'Small picture';

  @override
  String get helpFor => 'Help for this step';

  @override
  String get helpStart => 'How it works';

  @override
  String get helpStartText =>
      'Bizzilla turns a photo into a cross stitch pattern in four steps. The tabs at the bottom follow them:\n\n1. Colours: choose how many thread colours to use.\n2. Compare: see which version looks best, and divide it into stitches.\n3. Edit: change stitches and colours by hand. You can also leave it as it is.\n4. Pattern: give each colour a symbol, and save the pattern as a PDF.\n\nThe first time, each step opens once the one before it is done. You can go back to an earlier step at any time. Each new attempt becomes another version, so you never lose the ones you have. Delete versions that you don’t need.\n\nIf this is your first pattern, keep the settings as they are, press the main button in each step, and look around afterwards.\n\nYou can also start without a photo. Press Blank canvas on the start screen, choose a size, and draw your own pattern. It then has only the steps Edit and Pattern.\n\nOpen a project also opens patterns from other cross stitch programs, if they are OXS files. That starts a new project without a photo, and the original file stays as it is. The pattern gets Bizzilla’s own symbols. If there is something that Bizzilla can’t show, such as buttons, it tells you.';

  @override
  String get helpColorsText =>
      'A photo has thousands of colours. Here you choose the few that you’ll stitch with.\n\n• Crop and adjust photo: turn, straighten or crop the photo, or change its brightness and colours. A photo that shows mostly what you want to stitch gives the best pattern. It’s best to do this first, because later it starts a new project.\n• Number of colours: Bizzilla picks the threads that suit the photo best. More colours give more detail, but more work.\n• Colours to use: DMC, Anchor, Madeira or Cosmo threads, or any colours at all.\n• Only my threads: use just the threads you already have. Press the button beside it to mark them, or choose My threads in the menu of the start screen. The list stays on this device, and you can save it as a file to move it to another one.\n• Use all colours: every part of the photo gets the nearest thread, however many that takes.\n• Blended threads: with one strand each of two threads in the needle, you get a shade in between. Choose how many blends to use at most. They’re made of threads that the pattern has anyway.\n• Picked colours: small but important colours, such as eyes, can get lost. Tap them in the photo to make sure they’re used.\n• Classic matches colours like Cstitch. Natural matches them more like the eye does. Try both, and see which suits your photo.\n\nPress Create when you’re ready.';

  @override
  String get helpCompareText =>
      'Choose a version from the list above the picture. On a wide screen you see two side by side, and on a phone you hold the button below the picture to see the other.\n\nThen choose how many pixels of the photo become one stitch. Larger squares give a smaller pattern with less detail. Or press the ruler to choose the finished size: how many stitches you want, or how wide or tall it should be on your fabric.\n\n• Median gives each stitch the colour that is nearest to its whole square. This usually looks best.\n• Most common gives it the colour that covers most of the square.\n\nPress Make pattern to continue.\n\nOr press Outlines and edges first, to find details that full stitches can’t show. Thin dark lines become backstitch, which works best for drawings, cartoons and logos. Slanted edges become smoother with three-quarter and quarter stitches. Turn each on or off, or ask for fewer or more, and hold the buttons on the picture to compare with the photo or with full stitches only.';

  @override
  String get helpEditText =>
      'Here you can improve the pattern by hand. Every change can be undone, even after you close the project and open it again.\n\n• Move: look around without changing anything.\n• Draw: drag over squares to colour them.\n• Shapes: with Draw and full stitches, the button beside the kinds of stitch offers lines, rectangles, circles and ovals. Drag from one end or corner to the other. On a computer, hold Shift for a straight line, a square or a circle.\n• Symmetry: with Draw and Fill, the button with two triangles makes everything appear mirrored too: left and right, top and bottom, or both. A dashed line shows the middle. With Move the middle, you can put it on a line, or on the squares themselves.\n• Fill: colour a connected area.\n• Replace: change a colour in the whole pattern.\n• Part stitches and backstitch: with Draw, choose what to stitch. Three-quarter, half and quarter stitches go to the corner of the square that you tap. A full stitch that loses a corner becomes a three-quarter stitch. For backstitch, drag from one corner of a square to another.\n• French knots and beads: with Draw, the last two kinds of stitch. Tap the middle, edge or corner of a square, or drag to the right place and let go. They go on top of the stitches, and stay if you change what is under them. A bead has the colour you chose, so look for a bead that is close to it.\n• Eraser: with Draw, Fill or Replace, leaves bare fabric instead of a colour. Squares without a stitch have a small dot. To leave out the background of a photo, choose Replace and Eraser, and tap its colours.\n• Detail: mark squares, for example around the eyes, and press Add detail. They get new colours straight from the photo.\n• Select, copy and paste: drag to select an area. Then drag inside it to move the stitches, or copy, mirror, turn or take them out. You can paste into another project too. What you move, paste or insert only becomes part of the pattern when you press Place.\n• Insert, the button with a plus beside the tools: puts text, motifs and borders in your pattern, whichever tool you are using.\n• Text, under Insert: writes words in letters of cross stitch. For small text there are letters of backstitch, with French knots for the dots. Or take the letters from a font on this device, in any height. Thin fonts look better with thicker lines, and most fonts need capitals of at least 12 stitches.\n• Motifs and borders, under Insert: small pictures to put in your pattern, once or as a border around it. To make one of your own, select it and choose Save the selection. Your motifs are there in every project. They stay on this device, so save the ones you want to keep as a file too. You can also open OXS files with small patterns from elsewhere.\n\nThe coloured button shows the colour you’re using. Tap it to choose another, or hold your finger on a square to pick up its colour. One of the choices there is a blend of two threads. Highlight one colour, the light bulb, makes everything else fade, so that you can see where this colour is.\n\nFabric colour, in the menu at the top, shows the pattern on coloured fabric. It’s the same for all patterns of a project.\n\nCanvas size, in the same menu, adds rows and columns on any side, for a border or some text, or takes them away. Trim bare fabric cuts the empty edges off. You see what would be lost before you agree.\n\nWith a mouse, the right button picks up a colour, or removes marks when you use Detail. The middle button chooses a colour for a square, or moves the picture when you drag.\n\nSome colours may be used for only a few stitches. The button Replace rare colours swaps them for similar ones so that you need fewer threads. Remove single stitches looks for stitches with no neighbour of the same colour, and shows what the pattern looks like without them.';

  @override
  String get helpPatternText =>
      'Each colour now has a symbol. Zoom in to see them. The small overview shows where you are, and you can drag in it to go somewhere else.\n\nTo change a symbol, tap a square and then the button with its thread. You can also choose the thread in the list. To see where a colour is, tap a stitch and turn on Highlight one colour, the light bulb.\n\nA French knot is a ring around the symbol of its colour, and a bead is a double ring. In the PDF, they have a list of their own.\n\nNo symbol is another one turned or mirrored. Patterns made before version 1.2 keep the symbols they had, in case you’re already stitching. To give one the new symbols, delete the pattern in this step and make it again.\n\nThe list also shows about how many skeins you need. That’s for crosses with two strands and backstitches with one, and French knots, from skeins of 8 metres, with some thread to spare. Your own stitching may need more or less.\n\nShopping list, above the list, shows which of these threads you still need. Tick a thread when you have enough of it, or copy the list to take it with you.\n\nPress Export when the pattern is ready:\n\n• PDF: to print, or to use in an app that follows your progress, such as Pattern Keeper. It holds the thread list and the numbered pages. Pattern Keeper asks you for the two numbers of each blended thread.\n• OXS: for other cross stitch programs.\n• Picture: to look at or share.\n\nIf you edit the stitches later, this step offers to update the pattern. Colours keep their symbols.';

  @override
  String get helpSaving => 'Saving and backup';

  @override
  String get helpSavingText =>
      'A project holds everything: the original photo, all versions, and every step you can undo. Save it often.\n\nBizzilla also keeps an automatic copy while you work. If the app closes unexpectedly, that copy is on the start screen under Unsaved work.\n\nBizzilla works without the internet, so your projects are only on this device. To be safe, choose Save a copy in the menu of a project, and keep the copy on another device or a USB stick.\n\nCameras often store where a photo was taken. Bizzilla removes that GPS location from its own copy when you open a photo, so your projects don’t reveal it. Your original file stays as it is.';

  @override
  String get helpCstitch => 'Projects from Cstitch';

  @override
  String get helpCstitchText =>
      'Open a project also opens .xst files from the original Cstitch, with their versions, changes and symbols. Your old file stays as it is, because Bizzilla saves a new project.\n\nAn .xst file doesn’t store the drawings of its symbols, only their numbers. On some computers Cstitch used other symbols for the same numbers. If you’re already stitching from a printed Cstitch pattern, compare a few symbols first.\n\nCstitch gave the darkest colour a blank square. Bizzilla gives it a symbol, because apps can’t read blank squares.';

  @override
  String get helpThreads => 'About thread colours';

  @override
  String get helpThreadsText =>
      'The makers don’t publish the exact screen colours of their threads. The colours in this app are close, but not exact, and every screen shows them differently. Compare the real threads before you buy many of them.\n\nDMC, Anchor, Madeira and Cosmo have nothing to do with this app and don’t endorse it.';

  @override
  String get helpKeys => 'Keyboard shortcuts';

  @override
  String get keyNew => 'New from a photo (start screen)';

  @override
  String get keyOpen => 'Open a project (start screen)';

  @override
  String get keyStages => 'Go to a step';

  @override
  String get keyNext => 'Do the main action of this step';

  @override
  String get keyZoom => 'Zoom in and out';

  @override
  String get keyWheel => 'Zoom at the pointer';

  @override
  String get wheel => 'Mouse wheel';

  @override
  String get keyVersions => 'Previous or next version';

  @override
  String get keyTools => 'Choose a tool in Edit';

  @override
  String get keyEscape => 'Clear the marks or the selection';

  @override
  String get arrows => 'Up/Down';

  @override
  String get shift => 'Shift';

  @override
  String get escape => 'Esc';

  @override
  String get enter => 'Enter';

  @override
  String symbolNamed(String name) {
    return 'Symbol $name';
  }

  @override
  String symbolRing(String name) {
    return 'Symbol $name in a circle';
  }

  @override
  String symbolCorners(String name) {
    return 'Symbol $name with corners';
  }

  @override
  String symbolDisc(String name) {
    return 'Symbol $name on a disc';
  }

  @override
  String skeinCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $count skeins',
      one: 'about 1 skein',
    );
    return '$_temp0';
  }

  @override
  String get photoDiffersTitle => 'Please check the colours';

  @override
  String get photoDiffers =>
      'This device reads the photo slightly differently from the one where Cstitch made the project. A few stitches may have another colour than before.';

  @override
  String get editFirst =>
      'Go to Edit first. You can leave the pattern as it is.';

  @override
  String get website => 'Website';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get sourceCode => 'Source code';

  @override
  String get adjustPhoto => 'Adjust photo';

  @override
  String get adjustPhotoButton => 'Crop and adjust photo…';

  @override
  String get adjustingPhoto => 'Adjusting the photo…';

  @override
  String get startOver => 'Undo all adjustments';

  @override
  String get done => 'Done';

  @override
  String get turnLeft => 'Turn left';

  @override
  String get turnRight => 'Turn right';

  @override
  String get cropShape => 'Shape';

  @override
  String get anyShape => 'Any shape';

  @override
  String get squareShape => 'Square';

  @override
  String get straighten => 'Straighten';

  @override
  String get contrast => 'Contrast';

  @override
  String get newProjectQuestion => 'Start a new project?';

  @override
  String get newProjectMessage =>
      'Your versions and patterns were made from the photo as it is now. With an adjusted photo you start a new project, and this one stays as it is.';

  @override
  String get continueAction => 'Continue';

  @override
  String get colorStrength => 'Colour strength';

  @override
  String get widthInStitches => 'Width in stitches';

  @override
  String get heightInStitches => 'Height in stitches';

  @override
  String largestSize(String size) {
    return 'This photo can be at most $size stitches, one for each pixel.';
  }

  @override
  String get tooManyStitches => 'This is too many stitches for one pattern.';

  @override
  String get outlinesAndEdges => 'Outlines and edges';

  @override
  String get outlinesAndEdgesMenu => 'Outlines and edges…';

  @override
  String get withOutlines => 'outlines';

  @override
  String get withEdges => 'smooth edges';

  @override
  String get findOutlines => 'Outlines in backstitch';

  @override
  String get findOutlinesHint =>
      'Thin dark lines become backstitch. Best for drawings, cartoons and logos.';

  @override
  String get smoothEdges => 'Smoother slanted edges';

  @override
  String get smoothEdgesHint =>
      'Uses three-quarter and quarter stitches. Some apps, such as Pattern Keeper, only track full stitches.';

  @override
  String get fewer => 'Fewer';

  @override
  String strengthOf(int strength, int strongest) {
    return '$strength of $strongest';
  }

  @override
  String get withoutDetails => 'Without';

  @override
  String get detailsExplained =>
      'Finds details in the photo that full stitches can’t show. Turn each on or off to see the difference. You can still change everything by hand later.';

  @override
  String detailsFound(int lines, int squares) {
    String _temp0 = intl.Intl.pluralLogic(
      lines,
      locale: localeName,
      other: '$lines backstitches',
      one: '1 backstitch',
      zero: 'No backstitches',
    );
    String _temp1 = intl.Intl.pluralLogic(
      squares,
      locale: localeName,
      other: '$squares divided squares',
      one: '1 divided square',
      zero: 'no divided squares',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get fewPixels =>
      'With this few pixels per stitch, not much can be found. Larger squares work better.';

  @override
  String get tooFewPixels =>
      'There are too few pixels per stitch to find anything. Go back and choose larger squares.';

  @override
  String get removeConfetti => 'Remove single stitches';

  @override
  String get removeConfettiMenu => 'Remove single stitches…';

  @override
  String get removeAction => 'Remove';

  @override
  String get before => 'Before';

  @override
  String get confettiExplained =>
      'Stitches with no neighbour of the same colour, also called confetti, take a lot of work: each one needs its own start and finish. They get the most similar colour around them.';

  @override
  String confettiUpTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Groups of up to $count stitches',
      one: 'Only single stitches',
    );
    return '$_temp0';
  }

  @override
  String get keepDetails => 'Keep details';

  @override
  String get keepDetailsHint =>
      'Leaves stitches that stand out, such as the light in an eye.';

  @override
  String get looking => 'Looking…';

  @override
  String stitchesChange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stitches change',
      one: '1 stitch changes',
    );
    return '$_temp0';
  }

  @override
  String get blankCanvas => 'Blank canvas';

  @override
  String get start => 'Start';

  @override
  String get eraser => 'Eraser';

  @override
  String get drawFirst => 'Draw something first.';

  @override
  String get openPicture => 'Open a picture';

  @override
  String get toolSelect => 'Select, copy and paste';

  @override
  String get toolSelectHint =>
      'Drag to select an area. Drag inside it to move the stitches.';

  @override
  String get copy => 'Copy';

  @override
  String get cut => 'Cut';

  @override
  String get paste => 'Paste';

  @override
  String get mirror => 'Mirror left and right';

  @override
  String get flipOver => 'Mirror top and bottom';

  @override
  String get clearArea => 'Take out the stitches';

  @override
  String get place => 'Place';

  @override
  String get placeHint => 'Drag it to the right spot, then press Place.';

  @override
  String get textMenu => 'Text…';

  @override
  String get addText => 'Text in stitches';

  @override
  String get yourText => 'Your text';

  @override
  String letterSize(int height) {
    String _temp0 = intl.Intl.pluralLogic(
      height,
      locale: localeName,
      other: 'Capitals $height stitches tall',
    );
    return '$_temp0';
  }

  @override
  String cantStitch(String characters) {
    return 'These characters can’t be stitched: $characters';
  }

  @override
  String get onlySelected => 'Only the selected area changes.';

  @override
  String get selectAll => 'Select everything';

  @override
  String get deleteKey => 'Delete';

  @override
  String get keyMovePiece => 'Move what isn’t placed yet';

  @override
  String get fullStitch => 'Full stitch';

  @override
  String get threeQuarterStitch => 'Three-quarter stitch';

  @override
  String get halfStitch => 'Half stitch';

  @override
  String get quarterStitch => 'Quarter stitch';

  @override
  String get backstitch => 'Backstitch';

  @override
  String get partHint =>
      'Tap near a corner of a square: the stitch goes there. Or drag over several';

  @override
  String get lineHint => 'Drag from one corner of a square to another';

  @override
  String get eraseLineHint => 'Tap a line to remove it, or drag over several';

  @override
  String get frenchKnot => 'French knot';

  @override
  String get bead => 'Bead';

  @override
  String get ornamentHint =>
      'Tap the middle, edge or corner of a square. Or drag to the right place and let go';

  @override
  String get eraseOrnamentHint =>
      'Tap a knot or bead to remove it, or drag over several';

  @override
  String stitchNamed(String name) {
    return 'Stitch: $name';
  }

  @override
  String knotCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count French knots',
      one: '1 French knot',
    );
    return '$_temp0';
  }

  @override
  String beadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count beads',
      one: '1 bead',
    );
    return '$_temp0';
  }

  @override
  String get knotsAndBeads => 'French knots and beads';

  @override
  String get threadOrBeadColor => 'Thread, or colour of the bead';

  @override
  String get howMany => 'How many';

  @override
  String get length => 'Length';

  @override
  String squares(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count squares',
      one: '1 square',
    );
    return '$_temp0';
  }

  @override
  String get thread => 'Thread';

  @override
  String backstitchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count backstitches',
      one: '1 backstitch',
    );
    return '$_temp0';
  }

  @override
  String get highlightColor => 'Highlight one colour';

  @override
  String get highlightHint => 'Tap a stitch to highlight its colour.';

  @override
  String get highlightUnused => 'This colour isn’t in the pattern';

  @override
  String get fabricColor => 'Fabric colour';

  @override
  String get fabricColorMenu => 'Fabric colour…';

  @override
  String get myThreads => 'My threads';

  @override
  String get fromMyThreads => 'my threads';

  @override
  String get myThreadsHint =>
      'Tick the threads you have. The number of skeins is optional.';

  @override
  String get brand => 'Brand';

  @override
  String get onlyThoseIHave => 'Only those I have';

  @override
  String get onlyMyThreads => 'Only my threads';

  @override
  String haveThreads(int count, String brand) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count $brand threads',
      one: 'You have 1 $brand thread',
      zero: 'Mark the $brand threads you have',
    );
    return '$_temp0';
  }

  @override
  String useAllMine(String brand) {
    return 'Use all my $brand colours';
  }

  @override
  String myBrand(String brand) {
    return 'My $brand';
  }

  @override
  String haveAll(String brand) {
    return 'I have all $brand threads';
  }

  @override
  String clearThreads(String brand) {
    return 'Clear my $brand list…';
  }

  @override
  String clearThreadsQuestion(String brand) {
    return 'Clear your $brand list?';
  }

  @override
  String get clearThreadsMessage =>
      'This can’t be undone. Your other brands stay as they are.';

  @override
  String get saveThreads => 'Save the list as a file…';

  @override
  String get openThreads => 'Open a list…';

  @override
  String get notThreads =>
      'No threads that Bizzilla knows were found in this file. It needs a line for each thread, with the brand and the number, such as DMC,310.';

  @override
  String get addOrReplace =>
      'Add the threads in this file to your list, or replace the whole list with them?';

  @override
  String get replaceMine => 'Replace';

  @override
  String get addToMine => 'Add';

  @override
  String threadsRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count threads were read.',
      one: '1 thread was read.',
    );
    return '$_temp0';
  }

  @override
  String threadsUnknown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines have threads that Bizzilla doesn’t know.',
      one: '1 line has a thread that Bizzilla doesn’t know.',
    );
    return '$_temp0';
  }

  @override
  String get skeinsUnknown => 'Number of skeins not given';

  @override
  String youHaveSkeins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'you have $count',
      one: 'you have 1',
    );
    return '$_temp0';
  }

  @override
  String get shoppingList => 'Shopping list';

  @override
  String get shoppingHint =>
      'Tick a thread when you have enough of it. It then also goes on the list of your threads.';

  @override
  String get copyList => 'Copy what is missing';

  @override
  String get copied => 'Copied';

  @override
  String get toBuy => 'To buy';

  @override
  String get youHave => 'You have these';

  @override
  String get beads => 'Beads';

  @override
  String beadsLike(String thread) {
    return 'A colour like $thread';
  }

  @override
  String get canvasSize => 'Canvas size';

  @override
  String get canvasSizeMenu => 'Canvas size…';

  @override
  String get canvasSizeHow =>
      'How many stitches to add on each side. A number below 0 takes them away.';

  @override
  String get leftSide => 'Left';

  @override
  String get rightSide => 'Right';

  @override
  String get topSide => 'Top';

  @override
  String get bottomSide => 'Bottom';

  @override
  String oneMore(String side) {
    return '$side: one more';
  }

  @override
  String oneLess(String side) {
    return '$side: one less';
  }

  @override
  String get trimFabric => 'Trim bare fabric';

  @override
  String cutsOff(String what) {
    return 'Cuts off $what.';
  }

  @override
  String get cutsNothing => 'No stitches are cut off.';

  @override
  String canvasLimits(String max) {
    return 'Each side can have from 1 to $max stitches, and part of the pattern must stay.';
  }

  @override
  String get changeSize => 'Change size';

  @override
  String get cutAndChange => 'Cut off and change';

  @override
  String get antiqueWhite => 'Antique white';

  @override
  String get cream => 'Cream';

  @override
  String get beige => 'Beige';

  @override
  String get lightPink => 'Light pink';

  @override
  String get lightBlue => 'Light blue';

  @override
  String get lightGreen => 'Light green';

  @override
  String get darkGreen => 'Dark green';

  @override
  String get navy => 'Navy';

  @override
  String symmetryNamed(String way) {
    return 'Symmetry: $way';
  }

  @override
  String get mirrorOff => 'Off';

  @override
  String get mirrorSides => 'Left and right';

  @override
  String get mirrorTopAndBottom => 'Top and bottom';

  @override
  String get mirrorBoth => 'Both ways';

  @override
  String get moveMiddle => 'Move the middle';

  @override
  String get resetMiddle => 'Middle of the pattern';

  @override
  String get middleHint => 'Tap or drag to where the middle should be';

  @override
  String get shapeFree => 'Freehand';

  @override
  String get shapeLine => 'Line';

  @override
  String get shapeRectangle => 'Rectangle';

  @override
  String get shapeFilledRectangle => 'Filled rectangle';

  @override
  String get shapeOval => 'Circle or oval';

  @override
  String get shapeFilledOval => 'Filled circle or oval';

  @override
  String shapeNamed(String shape) {
    return 'Shape: $shape';
  }

  @override
  String get shapeHint => 'Drag from one end or corner to the other';

  @override
  String get keyEven =>
      'While drawing a shape: straight line, square or circle';

  @override
  String get motifs => 'Motifs and borders';

  @override
  String get motifsMenu => 'Motifs and borders…';

  @override
  String get insert => 'Insert';

  @override
  String get motifsHint =>
      'Choose a motif to put it in your pattern, once or as a border.';

  @override
  String get selectFirst =>
      'Choose a motif to put it in your pattern, once or as a border. To save one of your own, first select it in the pattern.';

  @override
  String get saveSelection => 'Save the selection…';

  @override
  String get openMotif => 'Open a file…';

  @override
  String get saveMotif => 'Save as a motif';

  @override
  String get newMotif => 'My motif';

  @override
  String motifSaved(String name) {
    return '“$name” is in your motifs.';
  }

  @override
  String get renameMotif => 'Rename the motif';

  @override
  String get deleteMotifMessage =>
      'Patterns that use this motif stay as they are.';

  @override
  String get motifDeleted => 'The motif is deleted.';

  @override
  String moreFor(String name) {
    return 'More for $name';
  }

  @override
  String get saveAsFile => 'Save as a file…';

  @override
  String get notAMotif =>
      'Bizzilla can’t find any stitches in this file. Motifs are OXS files, from Bizzilla or another program.';

  @override
  String get yourMotifs => 'Your motifs';

  @override
  String get noMotifs =>
      'You haven’t saved any motifs yet. Those you save are here in every project.';

  @override
  String get motifsIncluded => 'Motifs from Bizzilla';

  @override
  String get bordersIncluded => 'Borders from Bizzilla';

  @override
  String get motifOnce => 'Once';

  @override
  String get motifAround => 'As a border';

  @override
  String get aroundPattern =>
      'Around the whole pattern. To put it around a part, first select that.';

  @override
  String get aroundSelection => 'Around the selected area, on the inside';

  @override
  String motifGap(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'At least $count squares between the motifs',
      one: 'At least 1 square between the motifs',
      zero: 'No room between the motifs',
    );
    return '$_temp0';
  }

  @override
  String borderMargin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count squares from the edge',
      one: '1 square from the edge',
      zero: 'Right at the edge',
    );
    return '$_temp0';
  }

  @override
  String get turnAlong => 'Turn along the sides';

  @override
  String get inCorners => 'One in each corner';

  @override
  String get noRoomForBorder =>
      'There’s no room for this border. Move it closer to the edge, or use a smaller motif.';

  @override
  String get motifHeart => 'Heart';

  @override
  String get motifStar => 'Star';

  @override
  String get motifSnowflake => 'Snowflake';

  @override
  String get motifFlower => 'Flower';

  @override
  String get motifTulip => 'Tulip';

  @override
  String get motifButterfly => 'Butterfly';

  @override
  String get motifTree => 'Christmas tree';

  @override
  String get motifHouse => 'House';

  @override
  String get motifBird => 'Bird';

  @override
  String get motifZigzag => 'Zigzag';

  @override
  String get motifWaves => 'Waves';

  @override
  String get motifDiamonds => 'Diamonds';

  @override
  String get motifGreekKey => 'Greek key';

  @override
  String get motifVine => 'Vine';

  @override
  String get motifHeartRow => 'Hearts';

  @override
  String get motifChecks => 'Checks';

  @override
  String get letters => 'Letters';

  @override
  String get lettersStitched => 'Cross stitch';

  @override
  String get lettersBackstitch => 'Backstitch (small text)';

  @override
  String get lettersFont => 'A font';

  @override
  String get chooseFont => 'Choose a font';

  @override
  String get nameOfFont => 'Name of the font';

  @override
  String get addFont => 'Add a font file…';

  @override
  String removeFont(String name) {
    return 'Remove $name';
  }

  @override
  String get fontRemoved => 'The font is removed from Bizzilla.';

  @override
  String get notAFont =>
      'Bizzilla can’t use this file. It needs a font (.ttf or .otf) with an alphabet.';

  @override
  String notInFont(String characters) {
    return 'This font doesn’t have these characters, so they may look different: $characters';
  }

  @override
  String get textTooLarge => 'This text is too large for a pattern.';

  @override
  String lineThickness(String value) {
    return 'Thickness of the lines: $value';
  }

  @override
  String get smaller => 'Smaller letters';

  @override
  String get larger => 'Larger letters';

  @override
  String blendCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count blends',
      one: '1 blend',
    );
    return '$_temp0';
  }

  @override
  String blendsUpTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Up to $count blends of two threads',
      one: 'Up to 1 blend of two threads',
      zero: 'No blended threads',
    );
    return '$_temp0';
  }

  @override
  String get blendsHint =>
      'One strand each of two of the chosen threads, for shades in between. More work to stitch, but no extra threads to buy.';

  @override
  String get fromBlend => 'A blend of two threads';

  @override
  String get blendHint =>
      'One strand of each. Similar threads look best together.';

  @override
  String get firstThread => 'First thread';

  @override
  String get secondThread => 'Second thread';

  @override
  String skeinsOfEach(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $count skeins of each',
      one: 'about 1 skein of each',
    );
    return '$_temp0';
  }
}
