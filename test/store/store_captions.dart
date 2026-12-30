final class StoreCaption {
  const StoreCaption(this.file, this.headline);

  final String file;
  final String headline;
}

const List<StoreCaption> kStoreCaptions = [
  StoreCaption('1-question', 'ورقة مش فاهمها؟'),
  StoreCaption('2-listen', 'اسمعها بتتشرح'),
  StoreCaption('3-required', 'اعرف المطلوب منك'),
  StoreCaption('4-date', 'ما يفوتكش ميعاد'),
  StoreCaption('5-share', 'ابعتها من واتساب'),
  StoreCaption('6-explain', 'وورقتي يشرحها'),
  StoreCaption('7-papers', 'ورقك كله معاك'),
];

const List<StoreCaption> kEnglishStoreCaptions = [
  StoreCaption('1-question', 'Confusing paper?'),
  StoreCaption('2-listen', 'Hear it explained'),
  StoreCaption('3-required', 'Know what to do'),
  StoreCaption('4-date', 'Never miss a date'),
  StoreCaption('5-share', 'Share from WhatsApp'),
  StoreCaption('6-explain', 'And get it explained'),
  StoreCaption('7-papers', 'All your papers'),
];

const Map<String, List<StoreCaption>> kStoreCaptionsByListing = {
  'ar': kStoreCaptions,
  'en-US': kEnglishStoreCaptions,
};
