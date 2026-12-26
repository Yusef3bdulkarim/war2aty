import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/papers/usecases/load_paper_image.dart';
import 'paper_photo_state.dart';

final class PaperPhotoCubit extends Cubit<PaperPhotoState> {
  PaperPhotoCubit(this._loadPaperImage) : super(const PaperPhotoMissing());

  final LoadPaperImage _loadPaperImage;

  Future<void> load(String paperId) async {
    final result = await _loadPaperImage(paperId);
    if (isClosed) return;
    result.when(ok: (bytes) => emit(PaperPhotoReady(bytes)), err: (_) {});
  }
}
