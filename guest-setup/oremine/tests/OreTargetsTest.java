package uk.whittaker.oremine;

import java.util.List;

final class OreTargetsTest {
    public static void main(String[] args) {
        expect("diamond", "diamond_ore", "deepslate_diamond_ore");
        expect(" DIAMOND, iron diamond_ore ", "diamond_ore", "deepslate_diamond_ore", "iron_ore", "deepslate_iron_ore");
        expect("minecraft:deepslate_gold_ore quartz nether_gold ancient_debris",
            "deepslate_gold_ore", "nether_quartz_ore", "nether_gold_ore", "ancient_debris");
        expect("copper redstone lapis_lazuli", "copper_ore", "deepslate_copper_ore",
            "redstone_ore", "deepslate_redstone_ore", "lapis_ore", "deepslate_lapis_ore");
        if (OreTargets.parse("all all").size() != 19) throw new AssertionError("Expected 19 distinct ore targets");
        if (!OreTargets.suggestions("dia").toList().equals(List.of("diamond", "diamond_ore")))
            throw new AssertionError("Diamond completion mismatch");
        for (String input : List.of("", ", ,", "diamond dirt", "diamond; mine dirt", "mod:diamond_ore")) {
            try { OreTargets.parse(input); }
            catch (IllegalArgumentException expected) { continue; }
            throw new AssertionError("Accepted invalid input: " + input);
        }
        System.out.println("OreTargetsTest: passed");
    }

    private static void expect(String input, String... expected) {
        var actual = OreTargets.parse(input);
        if (!actual.equals(List.of(expected))) throw new AssertionError(input + ": " + actual);
    }
}
