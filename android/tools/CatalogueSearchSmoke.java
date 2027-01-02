package com.mohanpednekar.panchatarka;

final class CatalogueSearchSmoke {
    private static int assertions;

    private static void check(boolean ok) {
        assertions++;
        if (!ok) throw new AssertionError("Catalogue matching case " + assertions);
    }

    public static void main(String[] args) {
        check(CatalogueSearch.matches("Sarvatobhadra · सर्वतोभद्र · Pandiagonal Magic Square", "PÁNDIAGONAL square"));
        check(CatalogueSearch.matches("Sarvatobhadra · सर्वतोभद्र · Pandiagonal Magic Square", "सर्वतोभद्र"));
        check(CatalogueSearch.matches("Pallanguzhi · பல்லாங்குழி · Seed-sowing tactics", "பல்லாங்குழி"));
        check(CatalogueSearch.matches("Turagapada · तुरगपद · Knight’s Tour", "knights tour"));
        check(CatalogueSearch.matches("Terhüchü · Nagaland · Angami Naga capture tactics", "terhuchu nagaland"));
        check(CatalogueSearch.matches("Dash Guti · वाराणसी · Varanasi · Two-triangle capture tactics", "varanasi"));
        check(CatalogueSearch.matches("Chakravyuha · चक्रव्यूह · Ring maze", "ring maze"));
        check(!CatalogueSearch.matches("Chakravyuha · चक्रव्यूह · Ring maze", "magic square"));
        check(CatalogueSearch.matches("", "  "));
        check(!CatalogueSearch.matches("", "magic"));
        check(CatalogueSearch.matches("Aadu Puli Attam · ஆடு புலி ஆட்டம் · Goat & Tiger", "GOAT tiger"));
        check(!CatalogueSearch.matches("Aadu Puli Attam · ஆடு புலி ஆட்டம் · Goat & Tiger", "GOAT square"));
        System.out.println("Catalogue search: " + assertions + " assertions passed");
    }
}
