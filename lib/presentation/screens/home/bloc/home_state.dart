import 'package:flutter/material.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/enums/offer_type.dart';
import '../../../../domain/entities/bank_offer.dart';
import '../../../../domain/entities/bank_summary.dart';
import '../../../../domain/entities/consumer_banner.dart';

abstract class HomeState extends Equatable {
  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {}

class HomeLoading extends HomeState {}

class HomeLoaded extends HomeState {
  final List<BankOffer> allOffers;
  final List<BankOffer> featuredOffers;
  final List<BankOffer> nearbyOffers;
  final List<Category> categories;
  final List<BankOffer> recentlyViewed;
  final OfferType selectedOfferType;

  /// Live bank directory; empty when `/api/banks` could not be reached.
  final List<BankSummary> banks;

  /// Active homepage-hero banners (may be empty in Stage 1).
  final List<ConsumerBanner> banners;

  /// Optional bank filter chip selection (null = all).
  final String? selectedBankCode;

  HomeLoaded({
    required this.allOffers,
    required this.featuredOffers,
    required this.nearbyOffers,
    required this.categories,
    required this.recentlyViewed,
    required this.selectedOfferType,
    this.banks = const [],
    this.banners = const [],
    this.selectedBankCode,
  });

  HomeLoaded copyWith({
    List<BankOffer>? allOffers,
    List<BankOffer>? featuredOffers,
    List<BankOffer>? nearbyOffers,
    List<Category>? categories,
    List<BankOffer>? recentlyViewed,
    OfferType? selectedOfferType,
    List<BankSummary>? banks,
    List<ConsumerBanner>? banners,
    String? selectedBankCode,
    bool clearBank = false,
  }) {
    return HomeLoaded(
      allOffers: allOffers ?? this.allOffers,
      featuredOffers: featuredOffers ?? this.featuredOffers,
      nearbyOffers: nearbyOffers ?? this.nearbyOffers,
      categories: categories ?? this.categories,
      recentlyViewed: recentlyViewed ?? this.recentlyViewed,
      selectedOfferType: selectedOfferType ?? this.selectedOfferType,
      banks: banks ?? this.banks,
      banners: banners ?? this.banners,
      selectedBankCode:
          clearBank ? null : (selectedBankCode ?? this.selectedBankCode),
    );
  }

  @override
  List<Object?> get props => [
    allOffers,
    featuredOffers,
    nearbyOffers,
    categories,
    recentlyViewed,
    selectedOfferType,
    banks,
    banners,
    selectedBankCode,
  ];
}

class HomeError extends HomeState {
  final String message;
  HomeError({required this.message});
  @override
  List<Object?> get props => [message];
}

class Category extends Equatable {
  final String name;
  final int count;
  final IconData icon;

  const Category({required this.name, required this.count, required this.icon});

  @override
  List<Object?> get props => [name, count, icon];
}
