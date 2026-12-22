import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/news_repository.dart';

final newsListProvider = FutureProvider<NewsPageResult>(
    (ref) => ref.read(newsRepositoryProvider).fetchNews(page: 1));

final newsDetailProvider = FutureProvider.family<NewsDetailResult, String>(
    (ref, slug) => ref.read(newsRepositoryProvider).fetchDetail(slug));

final analysesProvider = FutureProvider<AnalysesResult>(
    (ref) => ref.read(analysisRepositoryProvider).fetchAnalyses());

final analysisDetailProvider = FutureProvider.family<AnalysisItem, int>(
    (ref, id) => ref.read(analysisRepositoryProvider).fetchAnalysis(id));
