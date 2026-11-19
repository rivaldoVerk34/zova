import * as visualSearchService from './visualSearch.service.js';

export async function handleVisualSearch(req, res, next) {
  try {
    const { imageName, query, category, limit } = req.body;

    const results = await visualSearchService.performVisualSearch({
      queryTerm: query || imageName || '',
      categorySlug: category || null,
      limit: parseInt(limit || '10', 10),
    });

    return res.status(200).json({
      success: true,
      meta: {
        totalMatches: results.length,
        extractedFeatures: ['shape_recognition', 'color_histogram', 'brand_logo_similarity'],
        timestamp: new Date().toISOString(),
      },
      data: results,
    });
  } catch (err) {
    next(err);
  }
}
