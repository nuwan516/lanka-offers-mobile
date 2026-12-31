import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/semantics/offer_semantics.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../common/widgets/skeletons.dart';
import '../../../common/widgets/offer_card.dart';
import '../../../common/widgets/state_views.dart';
import '../cubit/nearby_cubit.dart';
import 'nearby_groups.dart';
import 'nearby_map.dart';

const List<double> _radii = [5, 10, 25, 50];

class NearbyView extends StatefulWidget {
  const NearbyView({super.key});

  @override
  State<NearbyView> createState() => _NearbyViewState();
}

class _NearbyViewState extends State<NearbyView> {
  bool _showMap = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<NearbyCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return BlocBuilder<NearbyCubit, NearbyState>(
      builder: (context, state) {
        final place =
            state.place.isDevice
                ? l10n.text('nearbyYourLocation')
                : state.place.name!;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 44,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          ChoiceChip(
                            avatar: Icon(
                              Icons.my_location,
                              size: 16,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            showCheckmark: false,
                            label: Text(l10n.text('nearbyUseMyLocation')),
                            selected: state.place.isDevice,
                            onSelected:
                                state.status == NearbyStatus.locating
                                    ? null
                                    : (_) => cubit.useDeviceLocation(),
                          ),
                          for (final city in presetCities)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 8,
                              ),
                              child: ChoiceChip(
                                showCheckmark: false,
                                label: Text(city.name!),
                                selected:
                                    !state.place.isDevice &&
                                    state.place.name == city.name,
                                onSelected: (_) => cubit.selectCity(city),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (state.issue != LocationIssue.none)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _IssueNotice(issue: state.issue),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            state.status == NearbyStatus.loaded
                                ? l10n.format('nearbyFound', {
                                  'count': state.offers.length,
                                  'radius': state.radiusKm.round(),
                                  'place': place,
                                })
                                : '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        PopupMenuButton<double>(
                          tooltip: l10n.text('nearbyRadius'),
                          initialValue: state.radiusKm,
                          onSelected: cubit.setRadius,
                          itemBuilder:
                              (_) => [
                                for (final r in _radii)
                                  PopupMenuItem(
                                    value: r,
                                    child: Text('${r.round()} km'),
                                  ),
                              ],
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Text(
                                  '${state.radiusKm.round()} km',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Icon(Icons.arrow_drop_down, size: 20),
                              ],
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor:
                                Theme.of(context).colorScheme.primary,
                          ),
                          onPressed: () => setState(() => _showMap = !_showMap),
                          icon: Icon(
                            _showMap ? Icons.list : Icons.map_outlined,
                            size: 20,
                          ),
                          label: Text(
                            l10n.text(_showMap ? 'viewList' : 'viewMap'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _results(context, state, l10n, secondary)),
          ],
        );
      },
    );
  }

  Widget _results(
    BuildContext context,
    NearbyState state,
    AppLocalizations l10n,
    Color secondary,
  ) {
    switch (state.status) {
      case NearbyStatus.idle:
      case NearbyStatus.locating:
      case NearbyStatus.loading:
        return const SkeletonBody();
      case NearbyStatus.failed:
        return LoadFailedView(onRetry: context.read<NearbyCubit>().refresh);
      case NearbyStatus.loaded:
        if (state.offers.isEmpty) {
          return StateMessage(
            icon: Icons.location_off_outlined,
            title: l10n.text('nearbyEmpty'),
            hint: l10n.text('nearbyEmptyHint'),
          );
        }
        if (_showMap) {
          return NearbyMap(
            place: state.place,
            radiusKm: state.radiusKm,
            offers: state.offers.where(OfferSemantics.canShowOnMap).toList(),
          );
        }
        final groups = groupByDistance(state.offers);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            for (final (i, group) in groups.indexed) ...[
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 16, bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          _groupTitle(l10n, group),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    Text(
                      '${group.offers.length}',
                      style: TextStyle(color: secondary),
                    ),
                  ],
                ),
              ),
              for (final offer in group.offers)
                OfferCard(
                  offer: offer,
                  contextOffers: state.offers,
                  branchAddress:
                      branchesFrom(
                        LatLng(state.place.latitude, state.place.longitude),
                        offer,
                      ).firstOrNull?.address,
                ),
            ],
            const SizedBox(height: 8),
            Text(
              l10n.text('nearbyNote'),
              style: TextStyle(color: secondary, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.text('nearbyPrivacy'),
              style: TextStyle(color: secondary, fontSize: 12.5, height: 1.4),
            ),
          ],
        );
    }
  }
}

String _groupTitle(AppLocalizations l10n, DistanceGroup group) {
  final from = group.fromKm?.round();
  final to = group.toKm?.round();
  if (from == null) return l10n.text('nearbyAreaGroup');
  if (to == null) return l10n.format('nearbyBeyond', {'km': from});
  if (from == 0) return l10n.format('nearbyWithin', {'km': to});
  return l10n.format('nearbyBetween', {'from': from, 'to': to});
}

class _IssueNotice extends StatelessWidget {
  const _IssueNotice({required this.issue});

  final LocationIssue issue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final message =
        issue == LocationIssue.unavailable
            ? l10n.text('nearbyUnavailable')
            : l10n.text('nearbyDenied');
    final canOpenSettings =
        issue == LocationIssue.deniedForever ||
        issue == LocationIssue.servicesOff;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: isDark ? const Color(0xFFF5C27A) : AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, height: 1.35),
            ),
          ),
          if (canOpenSettings)
            TextButton(
              onPressed: () => getIt<LocationService>().openAppSettings(),
              child: Text(l10n.openSettings),
            ),
        ],
      ),
    );
  }
}
