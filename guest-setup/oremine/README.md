# OreMine for Minecraft Java 26.3

Install the JAR into LiquidLauncher's persistent custom mods directory alongside Fabric API and the launcher-managed Baritone build `26.3-1.11.1-21-gd12a75c4`. Keep the Baritone prefix enabled and set to `#` to use these examples.

- `#oremine diamond` → targets both diamond ores.
- `#oremine diamond gold,iron` → targets both normal and deepslate variants of each overworld ore named.
- `#oremine minecraft:deepslate_diamond_ore nether_quartz_ore` → targets only the exact blocks named.
- `#oremine all` → includes all 18 vanilla ore variants and ancient debris, with no duplicates.
- `#stop` → stops current Baritone mining.

The command sets and saves the three standard Baritone settings `allowBreak`, `mineScanDroppedItems`, and `exploreForBlocks`, then delegates once to Baritone's own `mine` command. Those settings remain enabled after `#stop`. Invalid input is rejected before settings change. This is local command execution, not a server command.

Single-player is the default. For a multiplayer server that explicitly allows automation, you must opt in by adding `-Doremine.allowMultiplayer=true` to the client's Java arguments. This does not bypass any server restrictions.

## Build

Use the installed Minecraft 26.3 game JAR, Fabric Loader 0.20.1 JAR, Fabric API 0.165.0+26.3 JAR, and the above Baritone JAR, in that order:

```sh
JAVA_HOME=/path/to/jdk25 bash build.sh /path/minecraft.jar /path/fabric-loader.jar /path/fabric-api.jar /path/baritone.jar
```

Build produces `dist/OreMine-26.3.jar` after running the parser tests. Test a new release in a disposable single-player world with `#help oremine`, `#oremine diamond`, and `#stop`. Never test by connecting to a public server.
