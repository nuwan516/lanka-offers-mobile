import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class OfferImage extends StatelessWidget {
  const OfferImage({
    super.key,
    required this.imageUrl,
    required this.semanticLabel,
    this.name,
    this.aspectRatio = 16 / 9,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  final String? imageUrl;
  final String semanticLabel;

  /// Shop name; its first letter stands in for a missing picture.
  final String? name;
  final double aspectRatio;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final image =
        url == null || url.isEmpty
            ? _placeholder(context)
            : CachedNetworkImage(
              key: const ValueKey('offer_network_image'),
              imageUrl: url,
              imageBuilder: (_, provider) => _FittedImage(provider, aspectRatio),
              fadeInDuration: const Duration(milliseconds: 250),
              placeholder: (_, __) => _placeholder(context, loading: true),
              errorWidget: (_, __, ___) => _placeholder(context),
            );

    return Semantics(
      image: true,
      label: semanticLabel,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: SizedBox(
          key: const ValueKey('offer_image_frame'),
          width: double.infinity,
          child: AspectRatio(aspectRatio: aspectRatio, child: image),
        ),
      ),
    );
  }

  Widget _placeholder(BuildContext context, {bool loading = false}) =>
      Container(
        key: ValueKey(
          loading ? 'offer_image_loading' : 'offer_image_placeholder',
        ),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child:
            loading
                ? null
                : name == null || name!.isEmpty
                ? Icon(
                  Icons.image_not_supported_outlined,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )
                : ExcludeSemantics(
                  child: Text(
                    name!.characters.first.toUpperCase(),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
      );
}

/// Many banks send a shop logo, not a photo. Cropping a wide or tall logo cuts
/// its name off, so an image far from the frame's shape is shown whole.
class _FittedImage extends StatefulWidget {
  const _FittedImage(this.provider, this.frame);

  final ImageProvider provider;

  /// Width divided by height of the space the picture fills.
  final double frame;

  @override
  State<_FittedImage> createState() => _FittedImageState();
}

class _FittedImageState extends State<_FittedImage> {
  ImageStream? _stream;
  late final _listener = ImageStreamListener((info, _) {
    final ratio = info.image.width / info.image.height / widget.frame;
    info.dispose();
    final contain = ratio < 0.8 || ratio > 1.25;
    if (mounted && contain != _contain) setState(() => _contain = contain);
  }, onError: (_, __) {});
  bool _contain = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listen();
  }

  @override
  void didUpdateWidget(_FittedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.provider != widget.provider) _listen();
  }

  void _listen() {
    _stream?.removeListener(_listener);
    _stream = widget.provider.resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Padding(
      padding: EdgeInsets.all(_contain ? 8 : 0),
      child: Image(
        image: widget.provider,
        fit: _contain ? BoxFit.contain : BoxFit.cover,
      ),
    ),
  );
}
