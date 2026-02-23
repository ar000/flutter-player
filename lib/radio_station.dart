class RadioStation {
  final String name;
  final String url;
  final String description;

  RadioStation({
    required this.name,
    required this.url,
    this.description = "Radio internetowe",
  });
}
