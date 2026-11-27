import '../../domain/entities/pokemon_page.dart';
import 'pokemon_summary_model.dart';

/// A page of the `/pokemon` resource list: `{ next, results }`.
final class PokemonPageModel {
  const PokemonPageModel({required this.next, required this.results});

  factory PokemonPageModel.fromJson(Map<String, dynamic> json) {
    return PokemonPageModel(
      next: json['next'] as String?,
      results: [
        for (final item in json['results'] as List<dynamic>)
          PokemonSummaryModel.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  final String? next;
  final List<PokemonSummaryModel> results;

  PokemonPage toEntity() {
    return PokemonPage(
      items: [for (final model in results) model.toEntity()],
      // An empty page also ends the list, so we never keep asking forever.
      hasMore: next != null && results.isNotEmpty,
    );
  }
}
