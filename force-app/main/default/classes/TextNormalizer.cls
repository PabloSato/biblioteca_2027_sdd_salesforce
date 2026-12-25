public inherited sharing class TextNormalizer {
  // null = se cargan de Spelling_Exception__mdt.getAll() (valores de Spelling__c) la
  // primera vez que hagan falta. Los tests la asignan para usar excepciones propias.
  @TestVisible
  private static List<String> spellings;

  private static final String LOCALE = 'en_US';
  // Signos que se apartan al principio y al final de una palabra.
  private static final String SIGNS = '"\'()[]«»¿¡,.:;!?…';
  private static final String FOLD_FROM = 'áàâäãåéèêëíìîïóòôöõúùûüýÿç';
  private static final String FOLD_TO = 'aaaaaaeeeeiiiiooooouuuuyyc';
  private static final Set<String> ARTICLES = new Set<String>{
    'el',
    'la',
    'los',
    'las',
    'lo',
    'un',
    'una',
    'unos',
    'unas'
  };
  private static final Set<String> LOWER_WORDS = new Set<String>{
    'el',
    'la',
    'los',
    'las',
    'lo',
    'un',
    'una',
    'unos',
    'unas',
    'al',
    'del',
    'a',
    'ante',
    'bajo',
    'con',
    'contra',
    'de',
    'desde',
    'en',
    'entre',
    'hacia',
    'hasta',
    'para',
    'por',
    'según',
    'sin',
    'sobre',
    'tras',
    'y',
    'e',
    'o',
    'u',
    'ni',
    'que'
  };
  // Números romanos del I al XXXIX (matches() exige coincidencia completa).
  private static final Pattern ROMAN = Pattern.compile(
    '(?i)X{0,3}(IX|IV|V?I{0,3})'
  );

  public static String titleCase(String text) {
    String cleaned = clean(text);
    if (cleaned == null) {
      return null;
    }
    Map<String, String> singles = new Map<String, String>();
    List<MultiSpelling> multis = new List<MultiSpelling>();
    loadExceptions(singles, multis);

    List<String> tokens = cleaned.split(' ');
    List<String> out = new List<String>();
    Boolean forced = true;
    Integer i = 0;
    while (i < tokens.size()) {
      MultiMatch hit = findMulti(tokens, i, multis);
      if (hit != null) {
        out.add(hit.lead + hit.spelling + hit.trail);
        i += hit.size;
      } else {
        out.add(titleToken(tokens[i], forced, singles));
        i++;
      }
      forced = endsForcing(tokens[i - 1]);
    }
    return String.join(out, ' ');
  }

  public static String normalize(String text) {
    return normalizeWith(text, true);
  }

  public static String normalizeSearch(String text) {
    return normalizeWith(text, false);
  }

  /** The word without the SIGNS at its start and end (same signs as titleCase); null stays null. */
  public static String stripSigns(String word) {
    if (word == null) {
      return null;
    }
    Integer lead = leadingSigns(word);
    Integer trail = trailingSigns(word);
    if (lead + trail >= word.length()) {
      return '';
    }
    return word.substring(lead, word.length() - trail);
  }

  // ---------- Espacios y normalizado ----------

  private static String clean(String text) {
    if (text == null) {
      return null;
    }
    String result = text.replaceAll('\\s+', ' ').trim();
    return String.isEmpty(result) ? null : result;
  }

  private static String normalizeWith(String text, Boolean keepArticle) {
    String cleaned = clean(text);
    if (cleaned == null) {
      return null;
    }
    String lower = cleaned.toLowerCase(LOCALE);
    Integer space = lower.indexOf(' ');
    if (space > 0 && ARTICLES.contains(lower.substring(0, space))) {
      String article = lower.substring(0, space);
      String rest = lower.substring(space + 1);
      lower = keepArticle ? rest + ', ' + article : rest;
    }
    return fold(lower);
  }

  private static String fold(String text) {
    List<String> chars = new List<String>();
    for (Integer i = 0; i < text.length(); i++) {
      String c = text.substring(i, i + 1);
      Integer k = FOLD_FROM.indexOf(c);
      chars.add(k >= 0 ? FOLD_TO.substring(k, k + 1) : c);
    }
    return String.join(chars, '');
  }

  // ---------- Title case ----------

  private static String titleToken(
    String token,
    Boolean forced,
    Map<String, String> singles
  ) {
    List<String> parts = splitOnHyphen(token);
    List<String> out = new List<String>();
    for (Integer p = 0; p < parts.size(); p++) {
      Boolean force =
        p == 0 &&
        (forced ||
        parts[p].startsWith('¿') ||
        parts[p].startsWith('¡'));
      out.add(titleWord(parts[p], force, singles));
    }
    return String.join(out, '-');
  }

  private static List<String> splitOnHyphen(String token) {
    List<String> parts = new List<String>();
    Integer start = 0;
    for (Integer i = 0; i < token.length(); i++) {
      if (token.substring(i, i + 1) == '-') {
        parts.add(token.substring(start, i));
        start = i + 1;
      }
    }
    parts.add(token.substring(start));
    return parts;
  }

  private static String titleWord(
    String part,
    Boolean forced,
    Map<String, String> singles
  ) {
    Integer lead = leadingSigns(part);
    Integer trail = trailingSigns(part);
    if (lead + trail >= part.length()) {
      return part; // vacía o solo signos
    }
    String special = findException(part, lead, trail, singles);
    if (special != null) {
      return special;
    }
    String core = part.substring(lead, part.length() - trail);
    return part.substring(0, lead) +
      styleCore(core, forced) +
      part.substring(part.length() - trail);
  }

  private static String styleCore(String core, Boolean forced) {
    String lower = core.toLowerCase(LOCALE);
    if (ROMAN.matcher(core).matches()) {
      return core.toUpperCase(LOCALE);
    }
    if (lower.substring(0, 1).isNumeric()) {
      return lower;
    }
    if (LOWER_WORDS.contains(lower) && !forced) {
      return lower;
    }
    return capitalizeWord(lower);
  }

  // Mayúscula inicial y tras un punto o un apóstrofo interiores; el resto, como llega.
  private static String capitalizeWord(String lower) {
    List<String> chars = new List<String>();
    Boolean upperNext = true;
    for (Integer i = 0; i < lower.length(); i++) {
      String c = lower.substring(i, i + 1);
      chars.add(upperNext ? c.toUpperCase(LOCALE) : c);
      upperNext = c == '.' || c == '\'';
    }
    return String.join(chars, '');
  }

  private static Boolean endsForcing(String token) {
    return token.endsWith('.') || token.endsWith(':');
  }

  private static Integer leadingSigns(String word) {
    Integer n = 0;
    while (n < word.length() && SIGNS.contains(word.substring(n, n + 1))) {
      n++;
    }
    return n;
  }

  private static Integer trailingSigns(String word) {
    Integer n = 0;
    while (
      n < word.length() &&
      SIGNS.contains(word.substring(word.length() - 1 - n, word.length() - n))
    ) {
      n++;
    }
    return n;
  }

  // ---------- Excepciones ----------

  private static List<String> getSpellings() {
    if (spellings == null) {
      spellings = new List<String>();
      for (
        Spelling_Exception__mdt record : Spelling_Exception__mdt.getAll()
          .values()
      ) {
        spellings.add(record.Spelling__c);
      }
    }
    return spellings;
  }

  private static void loadExceptions(
    Map<String, String> singles,
    List<MultiSpelling> multis
  ) {
    for (String raw : getSpellings()) {
      String spelling = clean(raw);
      if (spelling == null) {
        continue;
      }
      if (spelling.contains(' ')) {
        multis.add(new MultiSpelling(spelling));
      } else {
        singles.put(spelling.toLowerCase(LOCALE), spelling);
      }
    }
    multis.sort(); // la más larga primero
  }

  // Excepción de una palabra: primero con sus signos pegados y, si no casa, quitándolos.
  private static String findException(
    String part,
    Integer lead,
    Integer trail,
    Map<String, String> singles
  ) {
    Integer len = part.length();
    for (Integer total = 0; total <= lead + trail; total++) {
      for (
        Integer a = Math.max(0, total - trail); a <= Math.min(lead, total); a++
      ) {
        Integer b = total - a;
        String key = part.substring(a, len - b).toLowerCase(LOCALE);
        if (singles.containsKey(key)) {
          return part.substring(0, a) +
            singles.get(key) +
            part.substring(len - b);
        }
      }
    }
    return null;
  }

  private static MultiMatch findMulti(
    List<String> tokens,
    Integer start,
    List<MultiSpelling> multis
  ) {
    for (MultiSpelling candidate : multis) {
      if (start + candidate.words.size() <= tokens.size()) {
        MultiMatch hit = matchMulti(tokens, start, candidate);
        if (hit != null) {
          return hit;
        }
      }
    }
    return null;
  }

  private static MultiMatch matchMulti(
    List<String> tokens,
    Integer start,
    MultiSpelling candidate
  ) {
    Integer n = candidate.words.size();
    for (Integer k = 1; k < n - 1; k++) {
      if (tokens[start + k].toLowerCase(LOCALE) != candidate.words[k]) {
        return null;
      }
    }
    String first = tokens[start];
    String last = tokens[start + n - 1];
    Integer a = 0;
    while (
      a <= leadingSigns(first) &&
      first.substring(a).toLowerCase(LOCALE) != candidate.words[0]
    ) {
      a++;
    }
    Integer b = 0;
    while (
      b <= trailingSigns(last) &&
      last.substring(0, last.length() - b).toLowerCase(LOCALE) !=
      candidate.words[n - 1]
    ) {
      b++;
    }
    if (a > leadingSigns(first) || b > trailingSigns(last)) {
      return null;
    }
    return new MultiMatch(
      first.substring(0, a),
      candidate.spelling,
      last.substring(last.length() - b),
      n
    );
  }

  private class MultiSpelling implements Comparable {
    public String spelling;
    public List<String> words = new List<String>();

    public MultiSpelling(String spelling) {
      this.spelling = spelling;
      for (String word : spelling.split(' ')) {
        words.add(word.toLowerCase(LOCALE));
      }
    }

    public Integer compareTo(Object other) {
      return ((MultiSpelling) other).words.size() - words.size();
    }
  }

  private class MultiMatch {
    public String lead;
    public String spelling;
    public String trail;
    public Integer size;

    public MultiMatch(
      String lead,
      String spelling,
      String trail,
      Integer size
    ) {
      this.lead = lead;
      this.spelling = spelling;
      this.trail = trail;
      this.size = size;
    }
  }
}
