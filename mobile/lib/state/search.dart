import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../models/property.dart';
import '../models/search.dart';
import '../models/user.dart';
import '../services/services.dart';
import 'session.dart';

/// What the person is searching for. Shared by the list and the map, and kept while
/// they move between tabs.
class SearchQuery {
  const SearchQuery({this.filters = PropertyFilters.empty, this.sort = SortOption.recommended});

  final PropertyFilters filters;
  final SortOption sort;
}

class SearchQueryNotifier extends Notifier<SearchQuery> {
  @override
  SearchQuery build() => const SearchQuery();

  void setFilters(PropertyFilters filters) {
    // "Nearest" needs a place to measure from.
    final sort = state.sort == SortOption.distance && filters.near == null ? SortOption.recommended : state.sort;
    state = SearchQuery(filters: filters, sort: sort);
  }

  void setSort(SortOption sort) => state = SearchQuery(filters: state.filters, sort: sort);

  void setText(String text) => setFilters(state.filters.copyWith(query: text));

  void reset() => state = const SearchQuery();
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, SearchQuery>(SearchQueryNotifier.new);

/// Every match at once, for the map.
final mapResultsProvider = FutureProvider.autoDispose<List<Property>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  final page = await ref
      .read(servicesProvider)
      .properties
      .search(PropertySearchParams(filters: query.filters, sort: query.sort, pageSize: 500));
  return page.items;
});

/// Everything the details page shows.
class ListingDetails {
  const ListingDetails({
    required this.property,
    required this.owner,
    required this.reviews,
    required this.reviewerNames,
  });

  final Property property;
  final PublicOwner? owner;
  final List<Review> reviews;
  final Map<String, String> reviewerNames;
}

/// Null when the listing doesn't exist or this person may not see it.
final listingDetailsProvider = FutureProvider.autoDispose.family<ListingDetails?, String>((ref, id) async {
  final services = ref.read(servicesProvider);
  final viewerId = ref.watch(sessionProvider.select((s) => s.user?.id));
  final property = await services.properties.getListing(id, viewerId);
  if (property == null) return null;
  final (owner, reviews) = await (
    services.users.getPublicOwner(property.ownerId),
    services.reviews.listForProperty(id),
  ).wait;
  final names = reviews.isEmpty
      ? const <String, String>{}
      : await services.users.getDisplayNames([for (final r in reviews) r.authorId]);
  return ListingDetails(property: property, owner: owner, reviews: reviews, reviewerNames: names);
});
