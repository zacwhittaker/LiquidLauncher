package uk.whittaker.oremine;

import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.stream.Stream;

final class OreTargets {
    private static final Map<String, List<String>> ALIASES = buildAliases();
    private static final Set<String> IDS = allIds();

    private OreTargets() {}

    static List<String> parse(String input) {
        var targets = new LinkedHashSet<String>();
        for (String piece : input.strip().split("[,\\s]+")) {
            if (piece.isEmpty()) continue;
            String token = piece.toLowerCase(Locale.ROOT);
            if (token.equals("all")) {
                targets.addAll(IDS);
            } else if (ALIASES.containsKey(token)) {
                targets.addAll(ALIASES.get(token));
            } else {
                String id = token.startsWith("minecraft:") ? token.substring(10) : token;
                if (!IDS.contains(id)) throw new IllegalArgumentException("Unknown ore: " + piece);
                targets.add(id);
            }
        }
        if (targets.isEmpty()) throw new IllegalArgumentException("Usage: #oremine <ores> (e.g. #oremine diamond gold)");
        return List.copyOf(targets);
    }

    static Stream<String> suggestions(String partial) {
        String prefix = partial.toLowerCase(Locale.ROOT);
        return Stream.of(
                   ALIASES.keySet().stream(), Stream.of("all"),
                   IDS.stream(), IDS.stream().map(id -> "minecraft:" + id))
            .flatMap(s -> s).distinct().filter(id -> id.startsWith(prefix));
    }

    private static Map<String, List<String>> buildAliases() {
        Map<String, List<String>> aliases = new LinkedHashMap<>();
        for (String ore : List.of("coal", "copper", "iron", "gold", "redstone", "lapis", "diamond", "emerald")) {
            aliases.put(ore, List.of(ore + "_ore", "deepslate_" + ore + "_ore"));
        }
        aliases.put("lapis_lazuli", aliases.get("lapis"));
        aliases.put("nether_gold", List.of("nether_gold_ore"));
        aliases.put("quartz", List.of("nether_quartz_ore"));
        aliases.put("nether_quartz", aliases.get("quartz"));
        aliases.put("ancient_debris", List.of("ancient_debris"));
        aliases.put("debris", aliases.get("ancient_debris"));
        aliases.put("netherite", aliases.get("ancient_debris"));
        return Collections.unmodifiableMap(aliases);
    }

    private static Set<String> allIds() {
        var ids = new LinkedHashSet<String>();
        ALIASES.values().forEach(ids::addAll);
        return Collections.unmodifiableSet(ids);
    }
}
