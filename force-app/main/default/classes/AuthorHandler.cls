public inherited sharing class AuthorHandler {
  // Title case de Alias__c y cálculo de Normalized_Alias__c (before insert / update).
  public static void normalizeAliases(List<Author__c> records) {
    for (Author__c author : records) {
      author.Alias__c = TextNormalizer.titleCase(author.Alias__c);
      author.Normalized_Alias__c = TextNormalizer.normalize(author.Alias__c);
    }
  }
}
