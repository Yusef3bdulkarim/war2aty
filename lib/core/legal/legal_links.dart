/// Where the app's published policy pages and support chat live (F27-T20).
///
/// One place, because the settings rows, the policy screen's footer, the pages
/// themselves (`legal/`, published to the `gh-pages` branch) and the Play
/// listing must not drift. `legal_links_test` asserts the URLs point at files
/// that actually exist in `legal/`, so a renamed page cannot leave a dead link
/// shipped inside the app.
///
/// Deliberately plain constants with no Flutter import: the domain layer reads
/// them too (CLAUDE.md §B1).
library;

/// The site these pages are served from — GitHub Pages, from the `gh-pages`
/// branch of the public repository (Q17).
const String legalSiteBase = 'https://yusef3bdulkarim.github.io/war2aty';

/// «سياسة الخصوصية» in full. This is the URL both stores take as *the*
/// privacy-policy link (F27-B4).
const String privacyPolicyUrl = '$legalSiteBase/privacy.html';

/// «شروط الاستخدام», carrying the "not legal/medical/financial advice"
/// disclaimer (F27-M5).
const String termsOfUseUrl = '$legalSiteBase/terms.html';

/// The app's page on Google Play.
const String storePageUrl =
    'https://play.google.com/store/apps/details?id=com.war2aty.app';

/// The owner's WhatsApp number for support, as people in Egypt dial it.
const String supportWhatsAppNumber = '01064715451';

/// One of the places the app can send the user outside itself.
///
/// An enum rather than a use case each, because the only thing that differs is
/// the destination — and because a closed set is what lets
/// `OpenLegalLink` be the single audited exit from the app.
enum LegalLink {
  /// The full privacy policy page.
  privacyPolicy,

  /// The terms of use page.
  termsOfUse,

  /// The support chat on WhatsApp.
  support,

  storePage;

  /// The destination, ready to hand to the platform.
  Uri get uri => switch (this) {
    LegalLink.privacyPolicy => Uri.parse(privacyPolicyUrl),
    LegalLink.termsOfUse => Uri.parse(termsOfUseUrl),
    LegalLink.storePage => Uri.parse(storePageUrl),
    LegalLink.support => Uri.https('wa.me', '/2$supportWhatsAppNumber'),
  };
}
