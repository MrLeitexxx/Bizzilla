// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'Annulla';

  @override
  String get save => 'Salva';

  @override
  String get delete => 'Elimina';

  @override
  String get undo => 'Annulla l’ultima modifica';

  @override
  String get redo => 'Ripeti la modifica';

  @override
  String get open => 'Apri';

  @override
  String get more => 'Di più';

  @override
  String get clear => 'Svuota';

  @override
  String get remove => 'Rimuovi';

  @override
  String get replace => 'Sostituisci';

  @override
  String get refresh => 'Aggiorna';

  @override
  String get name => 'Nome';

  @override
  String get width => 'Larghezza';

  @override
  String get height => 'Altezza';

  @override
  String get photo => 'Foto';

  @override
  String get yourPhoto => 'La tua foto';

  @override
  String get decimalPoint => ',';

  @override
  String get tagline => 'Trasforma le tue foto in schemi a punto croce';

  @override
  String get newFromPhoto => 'Nuovo da una foto';

  @override
  String get openProject => 'Apri un progetto';

  @override
  String get unsavedWork => 'Lavoro non salvato';

  @override
  String get neverSaved => 'Progetto mai salvato';

  @override
  String lastChanged(String when) {
    return 'Ultima modifica $when';
  }

  @override
  String get deleteUnsaved => 'Elimina il lavoro non salvato';

  @override
  String get deleteUnsavedQuestion => 'Eliminare il lavoro non salvato?';

  @override
  String get deleteUnsavedAll =>
      'Questo progetto non è mai stato salvato, quindi andrà perso del tutto.';

  @override
  String get deleteUnsavedPart =>
      'Il progetto resta com’era all’ultimo salvataggio.';

  @override
  String get yourProjects => 'I tuoi progetti';

  @override
  String get recentProjects => 'Progetti recenti';

  @override
  String get noProjects => 'I progetti compaiono qui dopo averli salvati.';

  @override
  String deleteNamed(String title) {
    return 'Elimina $title';
  }

  @override
  String get removeFromList => 'Togli da questo elenco';

  @override
  String deleteProjectQuestion(String title) {
    return 'Eliminare “$title”?';
  }

  @override
  String get deleteProjectMessage =>
      'Il progetto verrà eliminato da questo dispositivo. Le copie altrove restano.';

  @override
  String get notDeleted => 'Il progetto non è stato eliminato';

  @override
  String about(String app) {
    return 'Informazioni su $app';
  }

  @override
  String get legalese =>
      '© 2026 Leitex e collaboratori\nSoftware libero con licenza GNU GPL, versione 3 o successiva. È fornito senza alcuna garanzia.';

  @override
  String credits(String app) {
    return 'Una versione moderna di Cstitch di Tom Klein, con contributi di Simon Norberg e Michele Marino. $app è un progetto separato e non è approvato da loro.';
  }

  @override
  String get language => 'Lingua';

  @override
  String get systemLanguage => 'Come questo dispositivo';

  @override
  String get help => 'Aiuto';

  @override
  String get stageColors => 'Colori';

  @override
  String get stageCompare => 'Confronto';

  @override
  String get stageEdit => 'Modifica';

  @override
  String get stagePattern => 'Schema';

  @override
  String get autosaveFailed =>
      'Non è stato possibile scrivere la copia automatica. Salva il progetto manualmente.';

  @override
  String get saveChangesQuestion => 'Salvare le modifiche?';

  @override
  String hasUnsavedChanges(String title) {
    return '“$title” ha modifiche non salvate.';
  }

  @override
  String get dontSave => 'Non salvare';

  @override
  String get renameProject => 'Rinomina il progetto';

  @override
  String get rename => 'Rinomina';

  @override
  String get renameMenu => 'Rinomina…';

  @override
  String get saveAs => 'Salva con nome…';

  @override
  String get saveCopy => 'Salva una copia…';

  @override
  String get information => 'Informazioni';

  @override
  String get savePictureMenu => 'Salva questa immagine…';

  @override
  String infoFile(String name) {
    return 'File: $name';
  }

  @override
  String infoSize(int width, int height) {
    return 'Foto: $width × $height pixel';
  }

  @override
  String infoColors(int count) {
    return 'Colori nella foto: $count';
  }

  @override
  String infoFileSize(String size) {
    return 'Dimensione del file: $size';
  }

  @override
  String titleNotSaved(String title) {
    return '$title, non salvato';
  }

  @override
  String get myPattern => 'Il mio schema';

  @override
  String get openingProject => 'Apertura del progetto';

  @override
  String get thereIsUnsavedWork => 'C’è del lavoro non salvato';

  @override
  String get backupHasUnsaved =>
      'Questo progetto ha modifiche mai salvate su questo dispositivo. Prima aprile e salvale, oppure eliminale nella schermata iniziale.';

  @override
  String get gettingBackup => 'Scaricamento del backup';

  @override
  String get notAPhoto => 'Questo file non è una foto che si può aprire.';

  @override
  String get notAProject =>
      'Questo file non è un progetto di Bizzilla o Cstitch né uno schema OXS, oppure è danneggiato.';

  @override
  String get patternTooLarge =>
      'Questo schema è troppo grande per essere aperto.';

  @override
  String get leftOutTitle => 'Alcune cose non si possono mostrare';

  @override
  String leftOutMessage(String list) {
    return 'Bizzilla ha aperto lo schema, ma non può mostrare tutto com’era:\n\n$list\n\nIl file originale resta com’è.';
  }

  @override
  String leftOutOther(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count altri punti speciali o decorazioni',
      one: '1 altro punto speciale o decorazione',
    );
    return '$_temp0';
  }

  @override
  String leftOutOutside(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count punti fuori dallo schema',
      one: '1 punto fuori dallo schema',
    );
    return '$_temp0';
  }

  @override
  String leftOutNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count note sullo schema',
      one: '1 nota sullo schema',
    );
    return '$_temp0';
  }

  @override
  String leftOutMarks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segni su punti già fatti',
      one: '1 segno su un punto già fatto',
    );
    return '$_temp0';
  }

  @override
  String leftOutAsBackstitch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count punti margherita o perline lunghe, ora mostrati come punto scritto',
      one:
          '1 punto margherita o perlina lunga, ora mostrato come punto scritto',
    );
    return '$_temp0';
  }

  @override
  String get continueQuestion => 'Continuare da dove eri rimasto?';

  @override
  String get continueMessage =>
      'Ci sono modifiche a questo progetto mai salvate. Puoi continuare con quelle, oppure aprire il progetto com’era stato salvato.';

  @override
  String get continueWithChanges => 'Continua con le modifiche';

  @override
  String get openAsSaved => 'Apri com’era salvato';

  @override
  String get cantOpen => 'Impossibile aprire il file';

  @override
  String get newerFormat =>
      'Questo progetto è stato creato con una versione più recente. Aggiorna l’app.';

  @override
  String cantRead(String reason) {
    return 'Impossibile leggere il file. $reason';
  }

  @override
  String get saveProject => 'Salva il progetto';

  @override
  String get copySaved => 'Copia salvata';

  @override
  String get saved => 'Salvato';

  @override
  String get notSaved => 'Il file non è stato salvato';

  @override
  String cantWrite(String reason) {
    return 'Impossibile scrivere il file. C’è abbastanza spazio, e hai il permesso di salvare lì? $reason';
  }

  @override
  String get didntWork => 'Qualcosa è andato storto';

  @override
  String brandThreads(String brand) {
    return 'Fili $brand';
  }

  @override
  String useAllColors(String brand) {
    return 'Usa tutti i colori $brand';
  }

  @override
  String get colorsToUse => 'Colori da usare';

  @override
  String get numberOfColors => 'Numero di colori';

  @override
  String numberUpTo(String max) {
    return 'Inserisci un numero fino a $max';
  }

  @override
  String get classic => 'Classica';

  @override
  String get natural => 'Naturale';

  @override
  String get classicHint => 'Abbina i colori come fa Cstitch.';

  @override
  String get naturalHint => 'Abbina i colori come li vede l’occhio.';

  @override
  String get create => 'Crea';

  @override
  String get choosingColors => 'Scelta dei colori';

  @override
  String get pickHint =>
      'Per essere sicuro che un colore venga usato, toccalo nella foto. Si aggiunge al numero qui sopra.';

  @override
  String pickedColors(int count) {
    return 'Colori scelti da te ($count)';
  }

  @override
  String allBrandColors(String brand) {
    return 'tutti i colori $brand';
  }

  @override
  String colorCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colori',
      one: '1 colore',
    );
    return '$_temp0';
  }

  @override
  String brandColorCount(int count, String brand) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colori $brand',
      one: '1 colore $brand',
    );
    return '$_temp0';
  }

  @override
  String stitchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count punti',
      one: '1 punto',
    );
    return '$_temp0';
  }

  @override
  String sizeInStitches(String size) {
    return '$size punti';
  }

  @override
  String get cantShow => 'Questa versione non si può mostrare.';

  @override
  String get deleteVersionQuestion => 'Eliminare questa versione?';

  @override
  String deleteColorsMessage(String label) {
    return '“$label” verrà eliminata. Gli schemi creati da questa restano.';
  }

  @override
  String deletePatternMessage(String label) {
    return '“$label” verrà eliminato, con tutte le modifiche che hai fatto.';
  }

  @override
  String get hideLeft => 'Nascondi il lato sinistro';

  @override
  String get showLeft => 'Mostra il lato sinistro';

  @override
  String get swapSides => 'Scambia i lati';

  @override
  String get moveSeparately => 'Muovi i lati separatamente';

  @override
  String get moveTogether => 'Muovi i lati insieme';

  @override
  String holdToSee(String label) {
    return 'Tieni premuto per vedere: $label';
  }

  @override
  String get chooseComparison => 'Scegli con cosa confrontare';

  @override
  String get showAll => 'Mostra tutto';

  @override
  String get deleteVersion => 'Elimina questa versione';

  @override
  String get makingPattern => 'Creazione dello schema';

  @override
  String get colorsFirst =>
      'Prima vai a Colori, per scegliere i colori da usare.';

  @override
  String patternFrom(String label) {
    return 'Schema da $label';
  }

  @override
  String stitchesAndSize(String stitches, String size) {
    return '$stitches punti, $size';
  }

  @override
  String get photoTooSmall =>
      'La foto è troppo piccola per quadretti di questa dimensione';

  @override
  String get smallerSquares => 'Quadretti più piccoli';

  @override
  String get largerSquares => 'Quadretti più grandi';

  @override
  String pixelsPerStitch(String size) {
    return '$size px per punto';
  }

  @override
  String get sizeCalculator => 'Misura finita';

  @override
  String get median => 'Mediana';

  @override
  String get medianHint => 'Usa il colore più vicino a tutto il quadretto';

  @override
  String get mostCommon => 'Più frequente';

  @override
  String get mostCommonHint =>
      'Usa il colore che copre più parte del quadretto';

  @override
  String get makePattern => 'Crea lo schema';

  @override
  String get patternFirst => 'Prima crea uno schema in Confronto.';

  @override
  String sizeResult(String stitches, String size, String pixels) {
    return '$stitches punti\n$size a lavoro finito\n$pixels px della foto per punto';
  }

  @override
  String get useThisSize => 'Usa questa misura';

  @override
  String get inches => 'Pollici';

  @override
  String get inch => 'pollice';

  @override
  String get inchSymbol => 'pollici';

  @override
  String get fabric => 'Tela';

  @override
  String stitchesPer(String count, String unit) {
    return '$count punti per $unit';
  }

  @override
  String stitchesPerUnit(String unit) {
    return 'Punti per $unit';
  }

  @override
  String get otherFabric => 'Altro…';

  @override
  String get useThisFabric => 'Usa questa tela';

  @override
  String sizeOnFabric(String size, String count, String unit) {
    return '$size su tela con $count punti per $unit';
  }

  @override
  String get toolMove => 'Sposta';

  @override
  String get toolMoveHint =>
      'Trascina per spostare; usa due dita o la rotella per lo zoom';

  @override
  String get toolDraw => 'Disegna';

  @override
  String get toolDrawHint => 'Trascina sui quadretti per colorarli';

  @override
  String get toolFill => 'Riempi';

  @override
  String get toolFillHint => 'Tocca un’area per colorarla tutta';

  @override
  String get toolReplaceHint =>
      'Tocca un colore per sostituirlo in tutto lo schema';

  @override
  String get toolDetail => 'Dettaglio';

  @override
  String get toolDetailHint => 'Segna dei quadretti, poi ricolorali dalla foto';

  @override
  String get colorToUse => 'Colore da usare';

  @override
  String replaceNamed(String color) {
    return 'Sostituisci $color';
  }

  @override
  String get gridColor => 'Colore della griglia';

  @override
  String get gridColorMenu => 'Colore della griglia…';

  @override
  String get alreadyBest =>
      'Questi quadretti corrispondono già al meglio alla foto';

  @override
  String get patternOptions => 'Opzioni dello schema';

  @override
  String get showGrid => 'Mostra la griglia';

  @override
  String get replaceRareMenu => 'Sostituisci i colori rari…';

  @override
  String get holdForPhoto => 'Tieni premuto per la foto';

  @override
  String get hidePhoto => 'Nascondi la foto';

  @override
  String get showPhoto => 'Mostra la foto';

  @override
  String get anyThread => 'Qualsiasi filo';

  @override
  String brandOnly(String brand) {
    return 'Solo $brand';
  }

  @override
  String get fewerColors => 'Meno colori';

  @override
  String get moreColors => 'Più colori';

  @override
  String get eraseMarks => 'Cancella i segni';

  @override
  String get addDetail => 'Aggiungi dettaglio';

  @override
  String get replaceThisColor => 'Sostituisci questo colore';

  @override
  String get black => 'Nero';

  @override
  String get grey => 'Grigio';

  @override
  String get white => 'Bianco';

  @override
  String get red => 'Rosso';

  @override
  String get yellow => 'Giallo';

  @override
  String get green => 'Verde';

  @override
  String get blue => 'Blu';

  @override
  String get pink => 'Rosa';

  @override
  String get replaceRare => 'Sostituisci i colori rari';

  @override
  String rareUpTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Colori con $count punti o meno',
      one: 'Colori con 1 solo punto',
    );
    return '$_temp0';
  }

  @override
  String replaceSome(int chosen, int total) {
    return 'Sostituisci $chosen di $total';
  }

  @override
  String get nothingToReplace => 'Non c’è niente da sostituire.';

  @override
  String becomes(String stitches, String color) {
    return '$stitches, diventa $color';
  }

  @override
  String get fromSquare => 'Questo quadretto nella foto';

  @override
  String get fromPattern => 'Questo schema';

  @override
  String get fromPicture => 'Un’immagine';

  @override
  String get fromFree => 'Qualsiasi colore';

  @override
  String get chooseFrom => 'Scegli da';

  @override
  String get now => 'Adesso';

  @override
  String get use => 'Usa';

  @override
  String get numberOrName => 'Numero o nome';

  @override
  String get byNumber => 'Per numero';

  @override
  String get nothingFound => 'Nessun risultato.';

  @override
  String get pictureToChoose => 'Immagine da cui scegliere un colore';

  @override
  String get tapTheColor => 'Tocca il colore che vuoi.';

  @override
  String get anotherPicture => 'Un’altra immagine…';

  @override
  String get hue => 'Tonalità';

  @override
  String get saturation => 'Saturazione';

  @override
  String get brightness => 'Luminosità';

  @override
  String get colorNumber => 'Codice del colore';

  @override
  String get viewSymbols => 'Simboli';

  @override
  String get viewBoth => 'Entrambi';

  @override
  String get tooManyColors => 'Troppi colori';

  @override
  String tooManyColorsMessage(int count) {
    return 'Ci sono $count simboli, e questo schema ha più colori. Prima usa “Sostituisci i colori rari” in Modifica.';
  }

  @override
  String get deleteFinishedQuestion => 'Eliminare questo schema?';

  @override
  String get deleteFinishedMessage =>
      'I simboli verranno eliminati. I punti restano in Modifica, quindi puoi creare di nuovo uno schema.';

  @override
  String get exportPattern => 'Esporta lo schema';

  @override
  String get pdfDetails => 'Da stampare, o da usare in app come Pattern Keeper';

  @override
  String get oxsDetails => 'Per altri programmi e app di punto croce';

  @override
  String get onePixel => 'Un pixel per ogni punto';

  @override
  String get exportNote =>
      'Questi file contengono solo lo schema finito. Il progetto conserva la foto, tutte le versioni e le modifiche annullabili.';

  @override
  String get showOverview => 'Mostra la panoramica';

  @override
  String get fabricMenu => 'Tela…';

  @override
  String get deleteMenu => 'Elimina…';

  @override
  String get outdated =>
      'I punti sono cambiati da quando hai creato questo schema.';

  @override
  String get keepBoth => 'Tieni entrambi';

  @override
  String get update => 'Aggiorna schema';

  @override
  String get makeThePattern => 'Crea lo schema finito';

  @override
  String get zoomToSymbols => 'Ingrandisci fino ai simboli';

  @override
  String get threads => 'Fili';

  @override
  String get exportMenu => 'Esporta…';

  @override
  String get onlyUnused => 'Solo simboli non usati';

  @override
  String get symbolsSwap => 'Un simbolo già usato viene scambiato';

  @override
  String get unused => 'Non usato';

  @override
  String get overview => 'Panoramica';

  @override
  String get zoomIn => 'Ingrandisci';

  @override
  String get zoomOut => 'Rimpicciolisci';

  @override
  String get actualSize => 'Dimensioni reali';

  @override
  String get makingPdf => 'Creazione del PDF';

  @override
  String get saveAsPdf => 'Salva come PDF';

  @override
  String get pdfIntro =>
      'Per la stampa, e per le app che seguono i tuoi progressi, come Pattern Keeper.';

  @override
  String get title => 'Titolo';

  @override
  String get patternByLabel => 'Schema di';

  @override
  String get photoByLabel => 'Foto di';

  @override
  String get licenceOrNotes => 'Licenza o note';

  @override
  String get insertLicence => 'Inserisci una licenza';

  @override
  String get paper => 'Carta';

  @override
  String get direction => 'Orientamento';

  @override
  String get chart => 'Griglia';

  @override
  String get portrait => 'Verticale';

  @override
  String get landscape => 'Orizzontale';

  @override
  String get fewestPages => 'Meno pagine possibile';

  @override
  String get symbolsOnly => 'Solo simboli';

  @override
  String get coloredEdges => 'Bordi colorati';

  @override
  String get colorsBehind => 'Colori dietro i simboli';

  @override
  String acrossPage(int count, String size) {
    return 'Punti per larghezza di pagina: $count (simboli di $size mm)';
  }

  @override
  String thickLines(int count) {
    return 'Linea spessa ogni $count punti';
  }

  @override
  String get includePhoto => 'Includi la foto';

  @override
  String get includeMap => 'Includi una mappa delle pagine';

  @override
  String get warnWide =>
      'Pattern Keeper potrebbe non leggere pagine larghe 100 o più punti.';

  @override
  String get warnLandscape =>
      'Pattern Keeper funziona meglio con pagine verticali.';

  @override
  String get warnLarge =>
      'Alcune app non leggono schemi con più di 999 punti per lato.';

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine',
      one: '1 pagina',
    );
    return '$_temp0';
  }

  @override
  String get saveMenu => 'Salva…';

  @override
  String get allRights => 'Tutti i diritti riservati';

  @override
  String get allRightsText => 'Tutti i diritti riservati.';

  @override
  String get personalUse => 'Solo uso personale';

  @override
  String get personalUseText =>
      'Puoi ricamare questo schema per te o come regalo. Ti preghiamo di non venderlo né condividerlo.';

  @override
  String get noRights => 'CC0 1.0 (nessun diritto riservato)';

  @override
  String pageOf(int page, int total) {
    return 'Pagina $page di $total';
  }

  @override
  String patternBy(String name) {
    return 'Schema di $name';
  }

  @override
  String photoBy(String name) {
    return 'Foto di $name';
  }

  @override
  String get finishedPicture => 'Immagine finita';

  @override
  String squaresAndStitches(int width, int height, String stitches) {
    return '$width × $height quadretti, $stitches';
  }

  @override
  String get threadsContinued => 'Fili, continua';

  @override
  String get pages => 'Pagine';

  @override
  String partOfChart(
    int firstColumn,
    int lastColumn,
    int firstRow,
    int lastRow,
  ) {
    return 'colonne $firstColumn–$lastColumn, righe $firstRow–$lastRow';
  }

  @override
  String similarTo(String thread) {
    return 'Simile a $thread';
  }

  @override
  String get backup => 'Backup';

  @override
  String get notConnected => 'Non connesso';

  @override
  String get disconnectQuestion => 'Scollegare Google Drive?';

  @override
  String get disconnectMessage =>
      'Le nuove modifiche non avranno più un backup. I backup che hai restano nel tuo Google Drive.';

  @override
  String get disconnect => 'Scollega';

  @override
  String get backupTitle =>
      'Conserva una copia dei tuoi progetti nel tuo Google Drive';

  @override
  String get backupIntro =>
      'Ogni volta che salvi un progetto, Bizzilla lo salva anche in una cartella chiamata Bizzilla nel tuo Google Drive. Puoi riaprirlo su questo o su un altro dispositivo.\n\nBizzilla vede solo i file che ha creato, e nessun altro riceve i tuoi progetti.\n\nUn progetto contiene la tua foto, senza la posizione GPS. Tienilo presente se condividi la cartella.';

  @override
  String get allowAccess =>
      'Scegli il tuo account Google e consenti l’accesso per continuare.';

  @override
  String get connectDrive => 'Collega Google Drive';

  @override
  String get backingUp => 'Backup in corso…';

  @override
  String waitingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count progetti in attesa di backup',
      one: '1 progetto in attesa di backup',
    );
    return '$_temp0';
  }

  @override
  String get backedUp => 'I nuovi salvataggi hanno un backup automatico';

  @override
  String get backUpNow => 'Fai il backup ora';

  @override
  String get yourBackups => 'I tuoi backup';

  @override
  String get noBackups => 'Non ce ne sono ancora.';

  @override
  String lastBackup(String when) {
    return 'Ultimo backup $when';
  }

  @override
  String get openCopy => 'Apri una copia';

  @override
  String get driveSignedOut =>
      'Google Drive non è più collegato. Collegalo di nuovo.';

  @override
  String get backupDamaged =>
      'Questo backup è danneggiato o è stato modificato in Google Drive.';

  @override
  String get driveNoAddress => 'Google Drive non ha fornito un indirizzo.';

  @override
  String get driveIncomplete => 'Google Drive non ha salvato tutto il file.';

  @override
  String get driveUnreachable =>
      'Google Drive non è raggiungibile. Controlla la connessione a Internet.';

  @override
  String get driveFull => 'Il tuo Google Drive è pieno.';

  @override
  String get driveApiOff =>
      'L’API di Google Drive è disattivata per questa app.';

  @override
  String get driveNoAccess =>
      'Bizzilla non ha accesso a Google Drive. Scollega, collega di nuovo e consenti l’accesso.';

  @override
  String get driveFileGone => 'Questo file non è più in Google Drive.';

  @override
  String driveError(int status) {
    return 'Google ha restituito un errore ($status). Riprova più tardi.';
  }

  @override
  String get addAccount =>
      'Prima aggiungi un account Google nelle impostazioni del dispositivo.';

  @override
  String signInFailed(String details) {
    return 'Accesso a Google non riuscito. Controlla la connessione a Internet e riprova. ($details)';
  }

  @override
  String get noBrowser => 'Impossibile aprire il browser.';

  @override
  String get accessNotGiven =>
      'Bizzilla non ha ottenuto l’accesso a Google Drive. Collega di nuovo e consenti l’accesso.';

  @override
  String get almostDone => 'Quasi fatto';

  @override
  String get closePage => 'Puoi chiudere questa pagina e tornare a Bizzilla.';

  @override
  String signInError(int status) {
    return 'Google ha restituito un errore ($status) durante l’accesso. Riprova più tardi.';
  }

  @override
  String cantBackUpDamaged(String title) {
    return '“$title” non è leggibile, quindi non ha un backup.';
  }

  @override
  String cantBackUpFile(String title, String reason) {
    return 'Impossibile aprire “$title”, quindi non ha un backup. $reason';
  }

  @override
  String get zoomWidth => 'Adatta alla larghezza';

  @override
  String get zoomHeight => 'Adatta all’altezza';

  @override
  String infoShown(String label) {
    return 'Sullo schermo: $label';
  }

  @override
  String get sharePicture => 'Immagine';

  @override
  String get sharePictureDetails => 'PNG, da guardare o condividere';

  @override
  String get smallPicture => 'Immagine piccola';

  @override
  String get helpFor => 'Aiuto per questo passaggio';

  @override
  String get helpStart => 'Come funziona';

  @override
  String get helpStartText =>
      'Bizzilla trasforma una foto in uno schema a punto croce in quattro passaggi. Le schede in basso li seguono:\n\n1. Colori: scegli quanti colori di filo usare.\n2. Confronto: guarda quale versione è migliore, e dividila in punti.\n3. Modifica: cambia punti e colori a mano. Puoi anche lasciarlo com’è.\n4. Schema: assegna un simbolo a ogni colore, e salva lo schema come PDF.\n\nLa prima volta, ogni passaggio si apre quando hai finito quello prima. Puoi tornare a un passaggio precedente in qualsiasi momento. Ogni nuovo tentativo diventa un’altra versione, quindi non perdi mai quelle che hai. Elimina le versioni che non ti servono.\n\nSe è il tuo primo schema, lascia le impostazioni come sono, premi il pulsante principale in ogni passaggio, e poi esplora con calma.\n\nPuoi anche iniziare senza una foto. Premi Tela vuota nella schermata iniziale, scegli una misura e disegna il tuo schema. Ha solo i passaggi Modifica e Schema.\n\nApri un progetto apre anche schemi di altri programmi di punto croce, se sono file OXS. Inizia così un nuovo progetto senza foto, e il file originale resta com’è. Lo schema riceve i simboli di Bizzilla. Se c’è qualcosa che Bizzilla non può mostrare, come i bottoni, ti avvisa.';

  @override
  String get helpColorsText =>
      'Una foto ha migliaia di colori. Qui scegli i pochi con cui ricamerai.\n\n• Ritaglia e regola la foto: ruota, raddrizza o ritaglia la foto, oppure cambia la luminosità e i colori. Una foto che mostra soprattutto ciò che vuoi ricamare dà lo schema migliore. Conviene farlo all’inizio, perché più tardi si crea un nuovo progetto.\n• Numero di colori: Bizzilla sceglie i fili più adatti alla foto. Più colori danno più dettaglio, ma anche più lavoro.\n• Colori da usare: fili DMC, Anchor, Madeira o Cosmo, oppure colori qualsiasi.\n• Solo i miei fili: usa soltanto i fili che hai già. Premi il pulsante accanto per segnarli, oppure scegli I miei fili nel menu della schermata iniziale. La lista resta su questo dispositivo, e puoi salvarla in un file per portarla su un altro.\n• Usa tutti i colori: ogni parte della foto riceve il filo più vicino, per quanti ne servano.\n• Fili misti: con un capo di ciascuno di due fili nell’ago ottieni una sfumatura intermedia. Scegli quanti misti usare al massimo. Sono fatti con fili che lo schema ha comunque.\n• Colori scelti da te: colori piccoli ma importanti, come gli occhi, possono perdersi. Toccali nella foto per essere sicuro che vengano usati.\n• Classica abbina i colori come Cstitch. Naturale li abbina più come fa l’occhio. Prova entrambe, e guarda quale è più adatta alla tua foto.\n\nQuando sei pronto, premi Crea.';

  @override
  String get helpCompareText =>
      'Scegli una versione dall’elenco sopra l’immagine. Su uno schermo largo ne vedi due affiancate; sul telefono tieni premuto il pulsante sotto l’immagine per vedere l’altra.\n\nPoi scegli quanti pixel della foto diventano un punto. Quadretti più grandi danno uno schema più piccolo e con meno dettaglio. Oppure premi il righello per scegliere la misura finita: quanti punti vuoi, o quanto deve essere largo o alto sulla tua tela.\n\n• Mediana dà a ogni punto il colore più vicino a tutto il suo quadretto. Di solito è la scelta migliore.\n• Più frequente gli dà il colore che copre più parte del quadretto.\n\nPremi Crea lo schema per continuare.\n\nOppure premi prima Contorni e bordi, per trovare i dettagli che i punti interi non possono mostrare. Le linee scure e sottili diventano punto scritto, ideale per disegni, cartoni animati e loghi. I bordi obliqui diventano più lisci con tre quarti di punto e quarti di punto. Attiva o disattiva ciascuno, o chiedine meno o di più, e tieni premuti i pulsanti sull’immagine per confrontare con la foto o con i soli punti interi.';

  @override
  String get helpEditText =>
      'Qui puoi migliorare lo schema a mano. Ogni modifica si può annullare, anche dopo aver chiuso e riaperto il progetto.\n\n• Sposta: guardati intorno senza cambiare niente.\n• Disegna: trascina sui quadretti per colorarli.\n• Forme: con Disegna e i punti interi, il pulsante accanto ai tipi di punto offre linee, rettangoli, cerchi e ovali. Trascina da un’estremità o da un angolo all’altro. Sul computer, tieni premuto Maiusc per una linea dritta, un quadrato o un cerchio.\n• Simmetria: con Disegna e Riempi, il pulsante con due triangoli fa apparire tutto anche allo specchio: a sinistra e a destra, sopra e sotto, o in entrambe le direzioni. Una linea tratteggiata mostra il centro. Con Sposta il centro puoi metterlo su una linea, o sui quadretti stessi.\n• Riempi: colora un’area collegata.\n• Sostituisci: cambia un colore in tutto lo schema.\n• Punti parziali e punto scritto: con Disegna, scegli che cosa ricamare. I tre quarti di punto, i mezzi punti e i quarti di punto vanno nell’angolo del quadretto che tocchi. Un punto intero che perde un angolo diventa tre quarti di punto. Per il punto scritto, trascina da un angolo di un quadretto a un altro.\n• Punto nodini e perline: con Disegna, gli ultimi due tipi di punto. Tocca il centro, il bordo o l’angolo di un quadretto, oppure trascina fino al punto giusto e lascia. Vanno sopra i punti, e restano se cambi quello che c’è sotto. Una perlina ha il colore che hai scelto: cerca una perlina che gli somigli.\n• Gomma: con Disegna, Riempi o Sostituisci, lascia la tela vuota invece di un colore. I quadretti senza punto hanno un puntino. Per togliere lo sfondo di una foto, scegli Sostituisci e Gomma, e tocca i suoi colori.\n• Dettaglio: segna dei quadretti, per esempio intorno agli occhi, e premi Aggiungi dettaglio. Ricevono nuovi colori direttamente dalla foto.\n• Seleziona, copia e incolla: trascina per selezionare un’area. Poi trascina al suo interno per spostare i punti, oppure copiali, specchiali, ruotali o toglili. Puoi incollare anche in un altro progetto. Ciò che sposti, incolli o inserisci entra nello schema solo quando premi Posiziona.\n• Inserisci, il pulsante con un più accanto agli strumenti: mette testo, motivi e bordi nello schema, qualunque strumento tu stia usando.\n• Testo, sotto Inserisci: scrive parole con lettere a punto croce. Per i testi piccoli ci sono lettere a punto scritto, con punti nodini per i puntini. Oppure prendi le lettere da un carattere di questo dispositivo, di ogni altezza. I caratteri sottili vengono meglio con linee più spesse, e quasi tutti hanno bisogno di maiuscole alte almeno 12 punti.\n• Motivi e bordi, sotto Inserisci: piccoli disegni da mettere nello schema, una volta sola o come bordo tutto intorno. Per crearne uno tuo, selezionalo e scegli Salva la selezione. I tuoi motivi sono a disposizione in ogni progetto. Restano su questo dispositivo, quindi salva anche come file quelli che vuoi conservare. Puoi anche aprire file OXS con piccoli schemi presi altrove.\n\nIl pulsante colorato mostra il colore che stai usando. Toccalo per sceglierne un altro, oppure tieni il dito su un quadretto per prendere il suo colore. Una delle scelte è un misto di due fili. Evidenzia un colore, la lampadina, attenua tutto il resto, così vedi dove si trova questo colore.\n\nColore della tela, nel menu in alto, mostra lo schema su una tela colorata. È lo stesso per tutti gli schemi di un progetto.\n\nDimensioni della tela, nello stesso menu, aggiunge righe e colonne su qualsiasi lato, per un bordo o una scritta, oppure le toglie. Taglia la tela vuota elimina i margini senza punti. Prima di confermare vedi che cosa andrebbe perso.\n\nCon il mouse, il tasto destro prende un colore, oppure toglie i segni quando usi Dettaglio. Il tasto centrale sceglie un colore per un quadretto, oppure sposta l’immagine se trascini.\n\nAlcuni colori possono servire solo per pochi punti. Il pulsante Sostituisci i colori rari li cambia con colori simili, così ti servono meno fili. Togli i punti isolati cerca i punti senza un vicino dello stesso colore e mostra lo schema senza di loro.';

  @override
  String get helpPatternText =>
      'Ogni colore ora ha un simbolo. Ingrandisci per vederli. La piccola panoramica mostra dove sei, e puoi trascinarla per andare altrove.\n\nPer cambiare un simbolo, tocca un quadretto e poi il pulsante con il suo filo. Puoi anche scegliere il filo nell’elenco. Per vedere dove si trova un colore, tocca un punto e attiva Evidenzia un colore, la lampadina.\n\nUn nodino è un cerchio attorno al simbolo del suo colore, e una perlina è un doppio cerchio. Nel PDF hanno un elenco tutto loro.\n\nNessun simbolo è un altro girato o riflesso. Gli schemi creati prima della versione 1.2 mantengono i loro simboli, nel caso tu stia già ricamando. Per usare i nuovi simboli, elimina lo schema in questo passaggio e crealo di nuovo.\n\nL’elenco mostra anche circa quante matassine servono. Vale per punti a croce con due capi e punti scritti con uno, e per i nodini, da matassine di 8 metri, con un po’ di filo in più. Il tuo ricamo può richiederne di più o di meno.\n\nLista degli acquisti, sopra l’elenco, mostra quali di questi fili ti mancano. Spunta un filo quando ne hai abbastanza, oppure copia la lista per portarla con te.\n\nQuando lo schema è pronto, premi Esporta:\n\n• PDF: da stampare, o da usare in un’app che segue i tuoi progressi, come Pattern Keeper. Contiene l’elenco dei fili e le pagine numerate. Pattern Keeper ti chiede i due numeri di ogni misto di fili.\n• OXS: per altri programmi di punto croce.\n• Immagine: da guardare o condividere.\n\nSe modifichi i punti più tardi, questo passaggio ti propone di aggiornare lo schema. I colori mantengono i loro simboli.';

  @override
  String get helpSaving => 'Salvataggio e backup';

  @override
  String get helpSavingText =>
      'Un progetto contiene tutto: la foto originale, tutte le versioni e ogni modifica che puoi annullare. Salvalo spesso.\n\nBizzilla tiene anche una copia automatica mentre lavori. Se l’app si chiude all’improvviso, trovi quella copia nella schermata iniziale, sotto Lavoro non salvato.\n\nBizzilla funziona senza Internet, quindi i tuoi progetti sono solo su questo dispositivo. Per sicurezza, scegli Salva una copia nel menu di un progetto, e conserva la copia su un altro dispositivo o su una chiavetta USB.\n\nLe fotocamere spesso salvano il luogo in cui è stata scattata una foto. Bizzilla toglie quella posizione GPS dalla propria copia quando apri una foto, così i tuoi progetti non la rivelano. Il tuo file originale resta com’è.';

  @override
  String get helpCstitch => 'Progetti di Cstitch';

  @override
  String get helpCstitchText =>
      'Apri un progetto apre anche i file .xst del Cstitch originale, con le loro versioni, modifiche e simboli. Il vecchio file resta com’è, perché Bizzilla salva un nuovo progetto.\n\nUn file .xst non contiene i disegni dei simboli, solo i loro numeri. Su alcuni computer Cstitch usava altri simboli per gli stessi numeri. Se stai già ricamando da uno schema stampato con Cstitch, prima confronta alcuni simboli.\n\nCstitch lasciava vuoto il quadretto del colore più scuro. Bizzilla gli dà un simbolo, perché le app non leggono i quadretti vuoti.';

  @override
  String get helpThreads => 'I colori dei fili';

  @override
  String get helpThreadsText =>
      'I produttori non pubblicano i colori esatti dei loro fili per lo schermo. I colori in questa app sono vicini, ma non esatti, e ogni schermo li mostra in modo diverso. Confronta i fili veri prima di comprarne molti.\n\nDMC, Anchor, Madeira e Cosmo non hanno alcun rapporto con questa app e non la approvano.';

  @override
  String get helpKeys => 'Scorciatoie da tastiera';

  @override
  String get keyNew => 'Nuovo da una foto (schermata iniziale)';

  @override
  String get keyOpen => 'Apri un progetto (schermata iniziale)';

  @override
  String get keyStages => 'Vai a un passaggio';

  @override
  String get keyNext => 'Esegui l’azione principale del passaggio';

  @override
  String get keyZoom => 'Ingrandisci e rimpicciolisci';

  @override
  String get keyWheel => 'Zoom sul puntatore';

  @override
  String get wheel => 'Rotella del mouse';

  @override
  String get keyVersions => 'Versione precedente o successiva';

  @override
  String get keyTools => 'Scegli uno strumento in Modifica';

  @override
  String get keyEscape => 'Togli i segni o la selezione';

  @override
  String get arrows => 'Su/Giù';

  @override
  String get shift => 'Maiusc';

  @override
  String get escape => 'Esc';

  @override
  String get enter => 'Invio';

  @override
  String symbolNamed(String name) {
    return 'Simbolo $name';
  }

  @override
  String symbolRing(String name) {
    return 'Simbolo $name in un cerchio';
  }

  @override
  String symbolCorners(String name) {
    return 'Simbolo $name con angoli';
  }

  @override
  String symbolDisc(String name) {
    return 'Simbolo $name su un disco';
  }

  @override
  String skeinCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'circa $count matassine',
      one: 'circa 1 matassina',
    );
    return '$_temp0';
  }

  @override
  String get photoDiffersTitle => 'Controlla i colori';

  @override
  String get photoDiffers =>
      'Questo dispositivo legge la foto in modo leggermente diverso da quello in cui Cstitch ha creato il progetto. Alcuni punti possono avere un colore diverso da prima.';

  @override
  String get editFirst =>
      'Vai prima a Modifica. Puoi lasciare lo schema com’è.';

  @override
  String get website => 'Sito web';

  @override
  String get privacyPolicy => 'Informativa sulla privacy';

  @override
  String get sourceCode => 'Codice sorgente';

  @override
  String get adjustPhoto => 'Regola la foto';

  @override
  String get adjustPhotoButton => 'Ritaglia e regola la foto…';

  @override
  String get adjustingPhoto => 'Regolazione della foto…';

  @override
  String get startOver => 'Annulla tutte le regolazioni';

  @override
  String get done => 'Fatto';

  @override
  String get turnLeft => 'Ruota a sinistra';

  @override
  String get turnRight => 'Ruota a destra';

  @override
  String get cropShape => 'Forma';

  @override
  String get anyShape => 'Qualsiasi forma';

  @override
  String get squareShape => 'Quadrata';

  @override
  String get straighten => 'Raddrizza';

  @override
  String get contrast => 'Contrasto';

  @override
  String get newProjectQuestion => 'Creare un nuovo progetto?';

  @override
  String get newProjectMessage =>
      'Le tue versioni e i tuoi schemi sono stati creati dalla foto com’è ora. Con la foto regolata si crea un nuovo progetto, e questo resta com’è.';

  @override
  String get continueAction => 'Continua';

  @override
  String get colorStrength => 'Intensità dei colori';

  @override
  String get widthInStitches => 'Larghezza in punti';

  @override
  String get heightInStitches => 'Altezza in punti';

  @override
  String largestSize(String size) {
    return 'Questa foto può avere al massimo $size punti, uno per pixel.';
  }

  @override
  String get tooManyStitches => 'Sono troppi punti per uno schema.';

  @override
  String get outlinesAndEdges => 'Contorni e bordi';

  @override
  String get outlinesAndEdgesMenu => 'Contorni e bordi…';

  @override
  String get withOutlines => 'contorni';

  @override
  String get withEdges => 'bordi lisci';

  @override
  String get findOutlines => 'Contorni a punto scritto';

  @override
  String get findOutlinesHint =>
      'Le linee scure e sottili diventano punto scritto. Ideale per disegni, cartoni animati e loghi.';

  @override
  String get smoothEdges => 'Bordi obliqui più lisci';

  @override
  String get smoothEdgesHint =>
      'Usa tre quarti di punto e quarti di punto. Alcune app, come Pattern Keeper, seguono solo i punti interi.';

  @override
  String get fewer => 'Meno';

  @override
  String strengthOf(int strength, int strongest) {
    return '$strength di $strongest';
  }

  @override
  String get withoutDetails => 'Senza';

  @override
  String get detailsExplained =>
      'Trova nella foto i dettagli che i punti interi non possono mostrare. Attiva o disattiva ciascuno per vedere la differenza. Potrai sempre cambiare tutto a mano più tardi.';

  @override
  String detailsFound(int lines, int squares) {
    String _temp0 = intl.Intl.pluralLogic(
      lines,
      locale: localeName,
      other: '$lines punti scritti',
      one: '1 punto scritto',
      zero: 'Nessun punto scritto',
    );
    String _temp1 = intl.Intl.pluralLogic(
      squares,
      locale: localeName,
      other: '$squares quadretti divisi',
      one: '1 quadretto diviso',
      zero: 'nessun quadretto diviso',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get fewPixels =>
      'Con così pochi pixel per punto si trova poco. Quadretti più grandi funzionano meglio.';

  @override
  String get tooFewPixels =>
      'Ci sono troppo pochi pixel per punto per trovare qualcosa. Torna indietro e scegli quadretti più grandi.';

  @override
  String get removeConfetti => 'Togli i punti isolati';

  @override
  String get removeConfettiMenu => 'Togli i punti isolati…';

  @override
  String get removeAction => 'Togli';

  @override
  String get before => 'Prima';

  @override
  String get confettiExplained =>
      'I punti senza un vicino dello stesso colore, detti anche coriandoli, danno molto lavoro: per ognuno bisogna iniziare e fermare il filo. Prendono il colore più simile tra quelli intorno.';

  @override
  String confettiUpTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gruppi fino a $count punti',
      one: 'Solo punti singoli',
    );
    return '$_temp0';
  }

  @override
  String get keepDetails => 'Mantieni i dettagli';

  @override
  String get keepDetailsHint =>
      'Lascia i punti che risaltano, come la luce in un occhio.';

  @override
  String get looking => 'Ricerca in corso…';

  @override
  String stitchesChange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count punti cambiano',
      one: '1 punto cambia',
    );
    return '$_temp0';
  }

  @override
  String get blankCanvas => 'Tela vuota';

  @override
  String get start => 'Inizia';

  @override
  String get eraser => 'Gomma';

  @override
  String get drawFirst => 'Prima disegna qualcosa.';

  @override
  String get openPicture => 'Apri un’immagine';

  @override
  String get toolSelect => 'Seleziona, copia e incolla';

  @override
  String get toolSelectHint =>
      'Trascina per selezionare un’area. Trascina al suo interno per spostare i punti.';

  @override
  String get copy => 'Copia';

  @override
  String get cut => 'Taglia';

  @override
  String get paste => 'Incolla';

  @override
  String get mirror => 'Specchia in orizzontale';

  @override
  String get flipOver => 'Specchia in verticale';

  @override
  String get clearArea => 'Togli i punti';

  @override
  String get place => 'Posiziona';

  @override
  String get placeHint => 'Trascina nel punto giusto, poi premi Posiziona.';

  @override
  String get textMenu => 'Testo…';

  @override
  String get addText => 'Testo a punti';

  @override
  String get yourText => 'Il tuo testo';

  @override
  String letterSize(int height) {
    String _temp0 = intl.Intl.pluralLogic(
      height,
      locale: localeName,
      other: 'Maiuscole alte $height punti',
    );
    return '$_temp0';
  }

  @override
  String cantStitch(String characters) {
    return 'Questi caratteri non si possono ricamare: $characters';
  }

  @override
  String get onlySelected => 'Cambia solo l’area selezionata.';

  @override
  String get selectAll => 'Seleziona tutto';

  @override
  String get deleteKey => 'Canc';

  @override
  String get keyMovePiece => 'Sposta ciò che non è ancora posizionato';

  @override
  String get fullStitch => 'Punto intero';

  @override
  String get threeQuarterStitch => 'Tre quarti di punto';

  @override
  String get halfStitch => 'Mezzo punto';

  @override
  String get quarterStitch => 'Quarto di punto';

  @override
  String get backstitch => 'Punto scritto';

  @override
  String get partHint =>
      'Tocca vicino a un angolo del quadretto: il punto va lì. Oppure trascina su più quadretti';

  @override
  String get lineHint => 'Trascina da un angolo di un quadretto a un altro';

  @override
  String get eraseLineHint =>
      'Tocca una linea per toglierla, oppure trascina su più linee';

  @override
  String get frenchKnot => 'Punto nodini';

  @override
  String get bead => 'Perlina';

  @override
  String get ornamentHint =>
      'Tocca il centro, il bordo o l’angolo di un quadretto. Oppure trascina fino al punto giusto e lascia';

  @override
  String get eraseOrnamentHint =>
      'Tocca un nodino o una perlina per toglierli, oppure trascina su più elementi';

  @override
  String stitchNamed(String name) {
    return 'Punto: $name';
  }

  @override
  String knotCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodini',
      one: '1 nodino',
    );
    return '$_temp0';
  }

  @override
  String beadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perline',
      one: '1 perlina',
    );
    return '$_temp0';
  }

  @override
  String get knotsAndBeads => 'Punto nodini e perline';

  @override
  String get threadOrBeadColor => 'Filo, o colore della perlina';

  @override
  String get howMany => 'Quantità';

  @override
  String get length => 'Lunghezza';

  @override
  String squares(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count quadretti',
      one: '1 quadretto',
    );
    return '$_temp0';
  }

  @override
  String get thread => 'Filo';

  @override
  String backstitchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count punti scritti',
      one: '1 punto scritto',
    );
    return '$_temp0';
  }

  @override
  String get highlightColor => 'Evidenzia un colore';

  @override
  String get highlightHint => 'Tocca un punto per evidenziare il suo colore.';

  @override
  String get highlightUnused => 'Questo colore non è nello schema';

  @override
  String get fabricColor => 'Colore della tela';

  @override
  String get fabricColorMenu => 'Colore della tela…';

  @override
  String get myThreads => 'I miei fili';

  @override
  String get fromMyThreads => 'i miei fili';

  @override
  String get myThreadsHint =>
      'Spunta i fili che hai. Il numero di matassine è facoltativo.';

  @override
  String get brand => 'Marca';

  @override
  String get onlyThoseIHave => 'Solo quelli che ho';

  @override
  String get onlyMyThreads => 'Solo i miei fili';

  @override
  String haveThreads(int count, String brand) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hai $count fili $brand',
      one: 'Hai 1 filo $brand',
      zero: 'Segna i fili $brand che hai',
    );
    return '$_temp0';
  }

  @override
  String useAllMine(String brand) {
    return 'Usa tutti i miei colori $brand';
  }

  @override
  String myBrand(String brand) {
    return 'I miei $brand';
  }

  @override
  String haveAll(String brand) {
    return 'Ho tutti i fili $brand';
  }

  @override
  String clearThreads(String brand) {
    return 'Svuota la mia lista $brand…';
  }

  @override
  String clearThreadsQuestion(String brand) {
    return 'Svuotare la tua lista $brand?';
  }

  @override
  String get clearThreadsMessage =>
      'Non si può annullare. Le altre marche restano come sono.';

  @override
  String get saveThreads => 'Salva la lista in un file…';

  @override
  String get openThreads => 'Apri una lista…';

  @override
  String get notThreads =>
      'In questo file non ci sono fili che Bizzilla conosce. Serve una riga per ogni filo, con la marca e il numero, come DMC,310.';

  @override
  String get addOrReplace =>
      'Aggiungere i fili di questo file alla tua lista, o sostituire tutta la lista?';

  @override
  String get replaceMine => 'Sostituisci';

  @override
  String get addToMine => 'Aggiungi';

  @override
  String threadsRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sono stati letti $count fili.',
      one: 'È stato letto 1 filo.',
    );
    return '$_temp0';
  }

  @override
  String threadsUnknown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count righe hanno fili che Bizzilla non conosce.',
      one: '1 riga ha un filo che Bizzilla non conosce.',
    );
    return '$_temp0';
  }

  @override
  String get skeinsUnknown => 'Numero di matassine non indicato';

  @override
  String youHaveSkeins(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ne hai $count',
      one: 'ne hai 1',
    );
    return '$_temp0';
  }

  @override
  String get shoppingList => 'Lista degli acquisti';

  @override
  String get shoppingHint =>
      'Spunta un filo quando ne hai abbastanza. Così va anche nella lista dei tuoi fili.';

  @override
  String get copyList => 'Copia ciò che manca';

  @override
  String get copied => 'Copiato';

  @override
  String get toBuy => 'Da comprare';

  @override
  String get youHave => 'Questi li hai';

  @override
  String get beads => 'Perline';

  @override
  String beadsLike(String thread) {
    return 'Un colore come $thread';
  }

  @override
  String get canvasSize => 'Dimensioni della tela';

  @override
  String get canvasSizeMenu => 'Dimensioni della tela…';

  @override
  String get canvasSizeHow =>
      'Quanti punti aggiungere su ogni lato. Un numero sotto lo 0 li toglie.';

  @override
  String get leftSide => 'Sinistra';

  @override
  String get rightSide => 'Destra';

  @override
  String get topSide => 'Sopra';

  @override
  String get bottomSide => 'Sotto';

  @override
  String oneMore(String side) {
    return '$side: uno in più';
  }

  @override
  String oneLess(String side) {
    return '$side: uno in meno';
  }

  @override
  String get trimFabric => 'Taglia la tela vuota';

  @override
  String cutsOff(String what) {
    return 'Taglia via $what.';
  }

  @override
  String get cutsNothing => 'Nessun punto viene tagliato via.';

  @override
  String canvasLimits(String max) {
    return 'Ogni lato può avere da 1 a $max punti, e una parte dello schema deve restare.';
  }

  @override
  String get changeSize => 'Cambia';

  @override
  String get cutAndChange => 'Taglia e cambia';

  @override
  String get antiqueWhite => 'Bianco antico';

  @override
  String get cream => 'Crema';

  @override
  String get beige => 'Beige';

  @override
  String get lightPink => 'Rosa chiaro';

  @override
  String get lightBlue => 'Azzurro';

  @override
  String get lightGreen => 'Verde chiaro';

  @override
  String get darkGreen => 'Verde scuro';

  @override
  String get navy => 'Blu scuro';

  @override
  String symmetryNamed(String way) {
    return 'Simmetria: $way';
  }

  @override
  String get mirrorOff => 'Disattivata';

  @override
  String get mirrorSides => 'Sinistra e destra';

  @override
  String get mirrorTopAndBottom => 'Sopra e sotto';

  @override
  String get mirrorBoth => 'In entrambe le direzioni';

  @override
  String get moveMiddle => 'Sposta il centro';

  @override
  String get resetMiddle => 'Centro dello schema';

  @override
  String get middleHint => 'Tocca o trascina dove deve stare il centro';

  @override
  String get shapeFree => 'A mano libera';

  @override
  String get shapeLine => 'Linea';

  @override
  String get shapeRectangle => 'Rettangolo';

  @override
  String get shapeFilledRectangle => 'Rettangolo pieno';

  @override
  String get shapeOval => 'Cerchio o ovale';

  @override
  String get shapeFilledOval => 'Cerchio o ovale pieno';

  @override
  String shapeNamed(String shape) {
    return 'Forma: $shape';
  }

  @override
  String get shapeHint => 'Trascina da un’estremità o da un angolo all’altro';

  @override
  String get keyEven =>
      'Mentre disegni una forma: linea dritta, quadrato o cerchio';

  @override
  String get motifs => 'Motivi e bordi';

  @override
  String get motifsMenu => 'Motivi e bordi…';

  @override
  String get insert => 'Inserisci';

  @override
  String get motifsHint =>
      'Scegli un motivo da mettere nello schema, una volta sola o come bordo.';

  @override
  String get selectFirst =>
      'Scegli un motivo da mettere nello schema, una volta sola o come bordo. Per salvarne uno tuo, prima selezionalo nello schema.';

  @override
  String get saveSelection => 'Salva la selezione…';

  @override
  String get openMotif => 'Apri un file…';

  @override
  String get saveMotif => 'Salva come motivo';

  @override
  String get newMotif => 'Il mio motivo';

  @override
  String motifSaved(String name) {
    return '“$name” è tra i tuoi motivi.';
  }

  @override
  String get renameMotif => 'Rinomina il motivo';

  @override
  String get deleteMotifMessage =>
      'Gli schemi che usano questo motivo restano come sono.';

  @override
  String get motifDeleted => 'Il motivo è stato eliminato.';

  @override
  String moreFor(String name) {
    return 'Altro per $name';
  }

  @override
  String get saveAsFile => 'Salva come file…';

  @override
  String get notAMotif =>
      'Bizzilla non trova punti in questo file. I motivi sono file OXS, di Bizzilla o di un altro programma.';

  @override
  String get yourMotifs => 'I tuoi motivi';

  @override
  String get noMotifs =>
      'Non hai ancora salvato motivi. Quelli che salvi saranno qui in ogni progetto.';

  @override
  String get motifsIncluded => 'Motivi di Bizzilla';

  @override
  String get bordersIncluded => 'Bordi di Bizzilla';

  @override
  String get motifOnce => 'Una volta';

  @override
  String get motifAround => 'Come bordo';

  @override
  String get aroundPattern =>
      'Intorno a tutto lo schema. Per metterlo intorno a una parte, prima selezionala.';

  @override
  String get aroundSelection => 'Intorno all’area selezionata, al suo interno';

  @override
  String motifGap(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Almeno $count quadretti tra i motivi',
      one: 'Almeno 1 quadretto tra i motivi',
      zero: 'Nessuno spazio tra i motivi',
    );
    return '$_temp0';
  }

  @override
  String borderMargin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A $count quadretti dal margine',
      one: 'A 1 quadretto dal margine',
      zero: 'Proprio sul margine',
    );
    return '$_temp0';
  }

  @override
  String get turnAlong => 'Ruota lungo i lati';

  @override
  String get inCorners => 'Uno in ogni angolo';

  @override
  String get noRoomForBorder =>
      'Non c’è posto per questo bordo. Avvicinalo al margine, o usa un motivo più piccolo.';

  @override
  String get motifHeart => 'Cuore';

  @override
  String get motifStar => 'Stella';

  @override
  String get motifSnowflake => 'Fiocco di neve';

  @override
  String get motifFlower => 'Fiore';

  @override
  String get motifTulip => 'Tulipano';

  @override
  String get motifButterfly => 'Farfalla';

  @override
  String get motifTree => 'Albero di Natale';

  @override
  String get motifHouse => 'Casa';

  @override
  String get motifBird => 'Uccellino';

  @override
  String get motifZigzag => 'Zigzag';

  @override
  String get motifWaves => 'Onde';

  @override
  String get motifDiamonds => 'Rombi';

  @override
  String get motifGreekKey => 'Greca';

  @override
  String get motifVine => 'Tralcio';

  @override
  String get motifHeartRow => 'Cuori';

  @override
  String get motifChecks => 'Scacchi';

  @override
  String get letters => 'Lettere';

  @override
  String get lettersStitched => 'Punto croce';

  @override
  String get lettersBackstitch => 'Punto scritto (testi piccoli)';

  @override
  String get lettersFont => 'Un carattere';

  @override
  String get chooseFont => 'Scegli un carattere';

  @override
  String get nameOfFont => 'Nome del carattere';

  @override
  String get addFont => 'Aggiungi un file di caratteri…';

  @override
  String removeFont(String name) {
    return 'Rimuovi $name';
  }

  @override
  String get fontRemoved => 'Il carattere è stato rimosso da Bizzilla.';

  @override
  String get notAFont =>
      'Bizzilla non può usare questo file. Serve un carattere (.ttf o .otf) con un alfabeto.';

  @override
  String notInFont(String characters) {
    return 'Questo carattere non ha questi segni, che quindi possono apparire diversi: $characters';
  }

  @override
  String get textTooLarge => 'Questo testo è troppo grande per uno schema.';

  @override
  String lineThickness(String value) {
    return 'Spessore delle linee: $value';
  }

  @override
  String get smaller => 'Lettere più piccole';

  @override
  String get larger => 'Lettere più grandi';

  @override
  String blendCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count colori misti',
      one: '1 colore misto',
    );
    return '$_temp0';
  }

  @override
  String blendsUpTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Al massimo $count misti di due fili',
      one: 'Al massimo 1 misto di due fili',
      zero: 'Nessun filo misto',
    );
    return '$_temp0';
  }

  @override
  String get blendsHint =>
      'Un capo di ciascuno di due dei fili scelti, per le sfumature intermedie. Più lavoro da ricamare, ma nessun filo in più da comprare.';

  @override
  String get fromBlend => 'Un misto di due fili';

  @override
  String get blendHint =>
      'Un capo di ciascuno. I fili simili stanno meglio insieme.';

  @override
  String get firstThread => 'Primo filo';

  @override
  String get secondThread => 'Secondo filo';

  @override
  String skeinsOfEach(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'circa $count matassine di ciascuno',
      one: 'circa 1 matassina di ciascuno',
    );
    return '$_temp0';
  }
}
