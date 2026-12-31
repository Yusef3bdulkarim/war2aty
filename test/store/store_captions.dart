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

const List<String> kStoreListings = ['ar', 'en-US'];
