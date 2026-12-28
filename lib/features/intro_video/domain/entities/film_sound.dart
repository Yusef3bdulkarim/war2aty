enum FilmSound {
  tap('tap'),
  shutter('shutter'),
  notification('notification');

  const FilmSound(this._name);

  final String _name;

  String get assetPath => 'assets/sounds/intro_video/$_name.wav';
}
