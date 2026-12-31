@isTest
private class TextNormalizerTest {
  // ---------- Title case ----------

  @isTest
  static void t1SpacesAreCollapsedAndTrimmed() {
    Test.startTest();
    String result = TextNormalizer.titleCase(' la isla\tdel\ntesoro ');
    Test.stopTest();
    Assert.areEqual(
      'La Isla del Tesoro',
      result,
      'Spaces trimmed and collapsed'
    );
  }

  @isTest
  static void t2InitialCapitalRestLowerAndLowercaseList() {
    Test.startTest();
    String isla = TextNormalizer.titleCase('lA iSla DeL tEsOrO');
    String mc = TextNormalizer.titleCase('McDonald');
    Test.stopTest();
    Assert.areEqual(
      'La Isla del Tesoro',
      isla,
      'Capital initial, lowercase list'
    );
    Assert.areEqual('Mcdonald', mc, 'Inner capitals are lost');
  }

  @isTest
  static void t3ForcedCapitalAfterPeriodAndColon() {
    Test.startTest();
    String result = TextNormalizer.titleCase('dune: el mesías');
    Test.stopTest();
    Assert.areEqual('Dune: El Mesías', result, 'Capital forced after colon');
  }

  @isTest
  static void t4ForcedCapitalByInvertedMarks() {
    Test.startTest();
    String result = TextNormalizer.titleCase('¿quién es el asesino?');
    Test.stopTest();
    Assert.areEqual(
      '¿Quién Es el Asesino?',
      result,
      'Inverted marks force capital'
    );
  }

  @isTest
  static void t5AttachedSignsDoNotForceCapitalExceptFirstWord() {
    Test.startTest();
    String paren = TextNormalizer.titleCase('Dune (el mesías)');
    String quoted = TextNormalizer.titleCase('"dune"');
    String first = TextNormalizer.titleCase('(el regreso)');
    Test.stopTest();
    Assert.areEqual(
      'Dune (el Mesías)',
      paren,
      'Parenthesis does not force capital'
    );
    Assert.areEqual('"Dune"', quoted, 'Quotes are kept');
    Assert.areEqual(
      '(El Regreso)',
      first,
      'First word is first despite leading sign'
    );
  }

  @isTest
  static void t6RomanNumerals() {
    Test.startTest();
    String vi = TextNormalizer.titleCase('lo que vi');
    String xxxix = TextNormalizer.titleCase('luis xxxix');
    String xl = TextNormalizer.titleCase('luis xl');
    Test.stopTest();
    Assert.areEqual('Lo que VI', vi, 'VI is a roman numeral');
    Assert.areEqual('Luis XXXIX', xxxix, 'XXXIX is a roman numeral');
    Assert.areEqual('Luis Xl', xl, 'XL is above the limit');
  }

  @isTest
  static void t7SingleWordExceptionIgnoresCaseNotAccents() {
    TextNormalizer.spellings = new List<String>{ 'FBI', 'TIA' };
    Test.startTest();
    String fbi = TextNormalizer.titleCase('guerra fbi');
    String tia = TextNormalizer.titleCase('mi tía');
    Test.stopTest();
    Assert.areEqual('Guerra FBI', fbi, 'Exception applied ignoring case');
    Assert.areEqual('Mi Tía', tia, 'Accent makes it a different word');
  }

  @isTest
  static void t8ExceptionOverridesFirstAndForcedCapital() {
    TextNormalizer.spellings = new List<String>{ 'iPhone' };
    Test.startTest();
    String first = TextNormalizer.titleCase('iphone: manual');
    String forced = TextNormalizer.titleCase('guía: iphone');
    Test.stopTest();
    Assert.areEqual('iPhone: Manual', first, 'Exception wins on first word');
    Assert.areEqual('Guía: iPhone', forced, 'Exception wins on forced capital');
  }

  @isTest
  static void t9ExceptionWithSignsThenWithout() {
    TextNormalizer.spellings = new List<String>{ 'VV.AA.', 'FBI' };
    Test.startTest();
    String vvaa = TextNormalizer.titleCase('vv.aa.');
    String fbi = TextNormalizer.titleCase('fbi, cia');
    Test.stopTest();
    Assert.areEqual('VV.AA.', vvaa, 'Whole word with signs matches');
    Assert.areEqual('FBI, Cia', fbi, 'Word without signs matches');
  }

  @isTest
  static void t10MultiWordExceptionLongestWins() {
    TextNormalizer.spellings = new List<String>{ 'EE.', 'EE. UU.' };
    Test.startTest();
    String result = TextNormalizer.titleCase('ee. uu., hoy');
    Test.stopTest();
    Assert.areEqual(
      'EE. UU., Hoy',
      result,
      'Longest exception wins, signs kept'
    );
  }

  @isTest
  static void t11Hyphens() {
    TextNormalizer.spellings = new List<String>{ 'FBI', 'CIA' };
    Test.startTest();
    String spider = TextNormalizer.titleCase('spider-man');
    String cara = TextNormalizer.titleCase('cara-a-cara');
    String guerra = TextNormalizer.titleCase('guerra fbi-cia');
    String luis = TextNormalizer.titleCase('luis-xiv');
    Test.stopTest();
    Assert.areEqual('Spider-Man', spider, 'Each part capitalised');
    Assert.areEqual('Cara-a-Cara', cara, 'Part after hyphen is never first');
    Assert.areEqual('Guerra FBI-CIA', guerra, 'Exceptions apply to parts');
    Assert.areEqual('Luis-XIV', luis, 'Roman numeral in part');
  }

  @isTest
  static void t12LetterAfterInnerPeriodOrApostrophe() {
    Test.startTest();
    String jrr = TextNormalizer.titleCase('j.r.r. tolkien');
    String obrien = TextNormalizer.titleCase('o\'brien');
    Test.stopTest();
    Assert.areEqual('J.R.R. Tolkien', jrr, 'Capital after inner periods');
    Assert.areEqual('O\'Brien', obrien, 'Capital after apostrophe');
  }

  @isTest
  static void t13WordStartingWithNumber() {
    Test.startTest();
    String odisea = TextNormalizer.titleCase('2001: una odisea');
    String asalto = TextNormalizer.titleCase('3ER asalto');
    Test.stopTest();
    Assert.areEqual(
      '2001: Una Odisea',
      odisea,
      'Number word kept, capital forced'
    );
    Assert.areEqual('3er Asalto', asalto, 'Rest of number word in lowercase');
  }

  @isTest
  static void t14EmptyReturnsNull() {
    Test.startTest();
    String fromNull = TextNormalizer.titleCase(null);
    String fromEmpty = TextNormalizer.titleCase('');
    String fromBlank = TextNormalizer.titleCase(' \t ');
    Test.stopTest();
    Assert.isNull(fromNull, 'null gives null');
    Assert.isNull(fromEmpty, 'empty gives null');
    Assert.isNull(fromBlank, 'blank gives null');
  }

  @isTest
  static void t15DeployedRecords() {
    Test.startTest();
    String result = TextNormalizer.titleCase('fbi cia tia mit vv.aa.');
    Test.stopTest();
    Assert.areEqual(
      'FBI CIA TIA MIT VV.AA.',
      result,
      'Deployed exceptions are used'
    );
  }

  @isTest
  static void t16ForcedCapitalAfterWordEndingWithPeriod() {
    Test.startTest();
    String result = TextNormalizer.titleCase('fin. el regreso');
    Test.stopTest();
    Assert.areEqual('Fin. El Regreso', result, 'Capital forced after period');
  }

  @isTest
  static void t17InvertedMarkForcesCapitalInTheMiddle() {
    Test.startTest();
    String question = TextNormalizer.titleCase('dune ¿el mesías?');
    String exclamation = TextNormalizer.titleCase('dune ¡el mesías!');
    Test.stopTest();
    Assert.areEqual(
      'Dune ¿El Mesías?',
      question,
      'Inverted question mark forces capital'
    );
    Assert.areEqual(
      'Dune ¡El Mesías!',
      exclamation,
      'Inverted exclamation mark forces capital'
    );
  }

  @isTest
  static void t18NumberWithInnerPeriodStaysLowercaseAfterPeriod() {
    Test.startTest();
    String result = TextNormalizer.titleCase('3.er asalto');
    Test.stopTest();
    Assert.areEqual('3.er Asalto', result, 'No capital inside a number word');
  }

  @isTest
  static void t19MultiWordExceptionAtTheEnd() {
    TextNormalizer.spellings = new List<String>{ 'EE. UU.' };
    Test.startTest();
    String result = TextNormalizer.titleCase('viaje a ee. uu.');
    Test.stopTest();
    Assert.areEqual(
      'Viaje a EE. UU.',
      result,
      'Exception matches the last words'
    );
  }

  @isTest
  static void t20MultiWordExceptionNeedsEveryWordToMatch() {
    TextNormalizer.spellings = new List<String>{ 'NY vs LA' };
    Test.startTest();
    String full = TextNormalizer.titleCase('ny vs la');
    String different = TextNormalizer.titleCase('ny con la');
    Test.stopTest();
    Assert.areEqual('NY vs LA', full, 'All words match the exception');
    Assert.areEqual('Ny con la', different, 'One different word, no match');
  }

  @isTest
  static void t21LongestMultiWordExceptionWinsWhenListedLast() {
    TextNormalizer.spellings = new List<String>{
      'EE. UU.',
      'EE. UU. de América'
    };
    Test.startTest();
    String result = TextNormalizer.titleCase('ee. uu. de américa');
    Test.stopTest();
    Assert.areEqual(
      'EE. UU. de América',
      result,
      'Longest multi-word exception wins'
    );
  }

  @isTest
  static void t22MultiWordExceptionKeepsLeadingSign() {
    TextNormalizer.spellings = new List<String>{ 'EE. UU.' };
    Test.startTest();
    String result = TextNormalizer.titleCase('(ee. uu.)');
    Test.stopTest();
    Assert.areEqual('(EE. UU.)', result, 'Leading sign is kept');
  }

  // ---------- Normalized ----------

  @isTest
  static void n1ArticleMovesToEnd() {
    Test.startTest();
    String isla = TextNormalizer.normalize(' La\tIsla del Tesoro ');
    String lo = TextNormalizer.normalize('Lo razonable');
    String hobbit = TextNormalizer.normalize('The Hobbit');
    Test.stopTest();
    Assert.areEqual('isla del tesoro, la', isla, 'Article moved to the end');
    Assert.areEqual('razonable, lo', lo, 'Lo is an article');
    Assert.areEqual('the hobbit', hobbit, 'Foreign articles stay');
  }

  @isTest
  static void n2ArticleDetectedBeforeRemovingAccents() {
    Test.startTest();
    String result = TextNormalizer.normalize('Él y yo');
    Test.stopTest();
    Assert.areEqual('el y yo', result, 'Él is not the article El');
  }

  @isTest
  static void n3OnlyWholeFirstWordWithoutSigns() {
    Test.startTest();
    String lala = TextNormalizer.normalize('La-La Land');
    String question = TextNormalizer.normalize('¿La isla?');
    Test.stopTest();
    Assert.areEqual('la-la land', lala, 'Hyphenated word is not an article');
    Assert.areEqual('¿la isla?', question, 'Attached sign blocks the article');
  }

  @isTest
  static void n4OnlyAnArticle() {
    Test.startTest();
    String result = TextNormalizer.normalize('El');
    Test.stopTest();
    Assert.areEqual('el', result, 'Lone article does not move');
  }

  @isTest
  static void n5AccentTable() {
    Test.startTest();
    String result = TextNormalizer.normalize(
      'ÁÀÂÄÃÅ ÉÈÊË ÍÌÎÏ ÓÒÔÖÕ ÚÙÛÜ ÝŸ Ç Ñ Ø Æ Œ Ł'
    );
    Test.stopTest();
    Assert.areEqual(
      'aaaaaa eeee iiii ooooo uuuu yy c ñ ø æ œ ł',
      result,
      'Accent folding table'
    );
  }

  @isTest
  static void n6EmptyReturnsNull() {
    Test.startTest();
    String fromNull = TextNormalizer.normalize(null);
    String fromEmpty = TextNormalizer.normalize('');
    String fromBlank = TextNormalizer.normalize(' \t ');
    Test.stopTest();
    Assert.isNull(fromNull, 'null gives null');
    Assert.isNull(fromEmpty, 'empty gives null');
    Assert.isNull(fromBlank, 'blank gives null');
  }

  // ---------- Search text ----------

  @isTest
  static void s1SearchRemovesArticle() {
    Test.startTest();
    String result = TextNormalizer.normalizeSearch(' La Ísla ');
    Test.stopTest();
    Assert.areEqual('isla', result, 'Leading article removed');
  }

  @isTest
  static void s2SearchOnlyAnArticle() {
    Test.startTest();
    String result = TextNormalizer.normalizeSearch('la');
    Test.stopTest();
    Assert.areEqual('la', result, 'Lone article is kept');
  }
}
