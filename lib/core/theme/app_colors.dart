import 'package:flutter/widgets.dart';

/// Semantic color palette, sourced exactly from the Waraqti design
/// (`Waraqti.dc.html`), all in [light]. Never rely on color alone to convey state (CLAUDE.md) —
/// always pair with text/icon.
final class AppColors {
  const AppColors({
    required this.brandPrimary,
    required this.brandDeep,
    required this.onBrand,
    required this.ink,
    required this.textBody,
    required this.textBodySoft,
    required this.textSecondary,
    required this.textMuted,
    required this.bgBase,
    required this.photoDesk,
    required this.surface,
    required this.surfaceAlt,
    required this.card,
    required this.surfaceNeutral,
    required this.surfaceTeal,
    required this.surfaceTealAlt,
    required this.borderSoft,
    required this.borderCool,
    required this.border,
    required this.borderStrong,
    required this.success,
    required this.successTint,
    required this.successInk,
    required this.successBorder,
    required this.mint,
    required this.mintSoft,
    required this.warning,
    required this.warningInk,
    required this.warningTint,
    required this.warningBorder,
    required this.iconMuted,
    required this.iconSubtle,
    required this.iconInfo,
    required this.textCaption,
    required this.textPlaceholder,
    required this.accentBlue,
    required this.accentBlueTint,
    required this.error,
    required this.errorTint,
    required this.switchTrackOff,
  });

  final Color brandPrimary;
  final Color brandDeep;
  final Color onBrand;

  final Color ink;

  /// Body copy — the design's dominant paragraph ink, one step lighter than
  /// [ink] so long text reads comfortably.
  final Color textBody;

  /// A softer body ink the design uses for lead paragraphs.
  final Color textBodySoft;

  final Color textSecondary;
  final Color textMuted;

  final Color bgBase;
  final Color photoDesk;
  final Color surface;
  final Color surfaceAlt;

  /// Raised cards and sheets — pure white throughout the design, so it reads
  /// as lifted against the warm off-white [surface].
  final Color card;

  /// Muted informational chip background (Home's usage counter).
  final Color surfaceNeutral;

  final Color surfaceTeal;
  final Color surfaceTealAlt;

  /// Hairline separators — the nav bar's top edge and card dividers.
  final Color borderSoft;

  /// Cool-toned outline for teal-tinted controls (the pick-image button).
  final Color borderCool;

  final Color border;
  final Color borderStrong;

  /// Inactive bottom-nav icons and labels.
  final Color iconMuted;

  /// Small supporting icons beside caption text.
  final Color iconSubtle;

  /// Icon inside an informational chip.
  final Color iconInfo;

  /// Caption / reassurance copy sitting under a control.
  final Color textCaption;

  /// Placeholder copy inside an empty input — one step lighter than
  /// [textMuted], which the design uses for the input's own icon.
  final Color textPlaceholder;

  final Color success;
  final Color successTint;

  /// Text and icons on [successTint] — darker than [success], which is a fill
  /// colour and does not carry enough contrast as small type.
  final Color successInk;

  /// Outline of a green block, the sibling of [warningBorder] — the empty
  /// «الفائتة» badge (F29-T10). Same reason: a tinted shape needs an edge to
  /// stay a shape against a warm surface.
  final Color successBorder;

  final Color mint;

  /// The pale mint the design writes on top of a brand-teal surface — the
  /// audio bar's controls. [mint] itself is too close to the teal behind it
  /// to read there. (The result hero's label is white instead: F21 #18.)
  final Color mintSoft;

  final Color warning;
  final Color warningInk;
  final Color warningTint;

  /// Outline of an amber block — the warnings card and the partial-result
  /// banner. A tinted panel needs an edge to stay a panel when the surface
  /// behind it is warm too.
  final Color warningBorder;

  /// Fourth category accent (government papers), alongside teal, amber and
  /// green. Used for icon tints and category chips.
  final Color accentBlue;
  final Color accentBlueTint;

  final Color error;
  final Color errorTint;

  /// An off (inactive) toggle switch's track — every settings toggle in the
  /// design shares this one grey.
  final Color switchTrackOff;

  /// Default light theme — the exact Waraqti hex values.
  static const AppColors light = AppColors(
    brandPrimary: Color(0xFF0E7C86),
    brandDeep: Color(0xFF0A5C64),
    onBrand: Color(0xFFFFFFFF),
    ink: Color(0xFF1D2B30),
    textBody: Color(0xFF3A474C),
    textBodySoft: Color(0xFF4A585E),
    textSecondary: Color(0xFF5A686E),
    textMuted: Color(0xFF8A969B),
    bgBase: Color(0xFFE9E6DF),
    photoDesk: Color(0xFFE9E6DF),
    surface: Color(0xFFF5F4EF),
    surfaceAlt: Color(0xFFF2EFE8),
    card: Color(0xFFFFFFFF),
    surfaceNeutral: Color(0xFFEFF3F0),
    surfaceTeal: Color(0xFFEEF4F5),
    surfaceTealAlt: Color(0xFFE4F1F2),
    borderSoft: Color(0xFFE7E4DC),
    borderCool: Color(0xFFDCE6E7),
    border: Color(0xFFE0DCD3),
    borderStrong: Color(0xFFC7C2B7),
    iconMuted: Color(0xFF9AA6AB),
    iconSubtle: Color(0xFF7A868B),
    iconInfo: Color(0xFF5A7A80),
    textCaption: Color(0xFF6B777C),
    textPlaceholder: Color(0xFF98A2A7),
    success: Color(0xFF2E9E63),
    successTint: Color(0xFFE1F2E9),
    successInk: Color(0xFF1E7A48),
    successBorder: Color(0xFFC8E6D6),
    mint: Color(0xFF34D0B4),
    mintSoft: Color(0xFF8FE6D4),
    warning: Color(0xFFC77B12),
    warningInk: Color(0xFF8A5A0E),
    warningTint: Color(0xFFFBEFD8),
    warningBorder: Color(0xFFF0D8A8),
    accentBlue: Color(0xFF2C63B6),
    accentBlueTint: Color(0xFFE6EEF9),
    error: Color(0xFFC4362A),
    errorTint: Color(0xFFFBECEA),
    switchTrackOff: Color(0xFFD7D2C7),
  );

  static AppColors of(BuildContext context) => light;
}
