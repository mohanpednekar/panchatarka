package com.mohanpednekar.panchatarka;

import java.text.Normalizer;
import java.util.Locale;

/** Filter existing player-visible catalogue labels, not engine identities. */
final class CatalogueSearch {
    private CatalogueSearch() {}

    static boolean matches(String label, String query) {
        String haystack = folded(label);
        for (String term : folded(query).split(" +"))
            if (!term.isEmpty() && !haystack.contains(term)) return false;
        return true;
    }

    private static String folded(String value) {
        return Normalizer.normalize(value, Normalizer.Form.NFKD)
            .toLowerCase(Locale.ROOT)
            .replaceAll("\\p{M}+", "")
            .replace("’", "").replace("'", "")
            .replaceAll("[\\p{P}\\p{S}\\p{Z}\\s]+", " ")
            .trim();
    }
}
