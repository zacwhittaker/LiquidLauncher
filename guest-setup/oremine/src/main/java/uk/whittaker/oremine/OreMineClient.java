package uk.whittaker.oremine;

import baritone.api.BaritoneAPI;
import baritone.api.IBaritone;
import baritone.api.command.Command;
import baritone.api.command.argument.IArgConsumer;
import baritone.api.utils.SettingsUtil;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientLifecycleEvents;
import net.minecraft.client.Minecraft;

import java.lang.System.Logger.Level;
import java.util.List;
import java.util.stream.Stream;

public final class OreMineClient implements ClientModInitializer {
    private static final System.Logger LOG = System.getLogger("OreMine");

    @Override
    public void onInitializeClient() {
        ClientLifecycleEvents.CLIENT_STARTED.register(client -> {
            var baritone = BaritoneAPI.getProvider().getPrimaryBaritone();
            var manager = baritone.getCommandManager();
            if (manager.getCommand("oremine") != null) {
                LOG.log(Level.WARNING, "An oremine command already exists; not replacing it.");
                return;
            }
            if (manager.getRegistry().register(new OreMineCommand(client, baritone))) {
                LOG.log(Level.INFO, "Registered the Baritone oremine command.");
            }
        });
    }

    private static final class OreMineCommand extends Command {
        private final Minecraft client;

        OreMineCommand(Minecraft client, IBaritone baritone) {
            super(baritone, "oremine");
            this.client = client;
        }

        @Override
        public void execute(String label, IArgConsumer args) {
            final List<String> ores;
            try {
                ores = OreTargets.parse(args.rawRest());
            } catch (IllegalArgumentException e) {
                logDirect(e.getMessage());
                return;
            }
            if (client.player == null || client.level == null) {
                logDirect("Join a world before using oremine.");
                return;
            }
            if (!client.hasSingleplayerServer() && !Boolean.getBoolean("oremine.allowMultiplayer")) {
                logDirect("OreMine defaults to single-player. Multiplayer requires permission and an explicit JVM opt-in.");
                return;
            }
            var manager = baritone.getCommandManager();
            if (manager.getCommand("mine") == null) {
                logDirect("This Baritone installation has no mine command.");
                return;
            }
            var settings = BaritoneAPI.getSettings();
            settings.allowBreak.value = true;
            settings.mineScanDroppedItems.value = true;
            settings.exploreForBlocks.value = true;
            SettingsUtil.save(settings);
            manager.execute("mine " + String.join(" ", ores));
        }

        @Override
        public Stream<String> tabComplete(String label, IArgConsumer args) {
            String prefix = "";
            while (args.hasAny()) prefix = args.getString();
            int comma = prefix.lastIndexOf(',');
            if (comma < 0) return OreTargets.suggestions(prefix);
            String earlier = prefix.substring(0, comma + 1);
            return OreTargets.suggestions(prefix.substring(comma + 1)).map(ore -> earlier + ore);
        }

        @Override
        public String getShortDesc() {
            return "Apply the mining preset and mine selected ores.";
        }

        @Override
        public List<String> getLongDesc() {
            return List.of(
                "Usage: #oremine diamond gold",
                "Names can be separated by commas or spaces. Short overworld names include both normal and deepslate variants.",
                "Use all for every vanilla ore and ancient debris, or an exact ID such as minecraft:deepslate_diamond_ore.",
                "Use #stop to cancel. Mine only in worlds and on servers where automation is allowed.");
        }
    }
}
