# Windows setup for Minecraft 26.3

This branch adds a setup kit to [LiquidLauncher 0.8.0](https://github.com/CCBlueX/LiquidLauncher/releases/tag/v0.8.0). It uses the verified upstream Windows installer instead of asking you to build a new executable. The profile pins LiquidBounce Nextgen 0.43.0 (build 18603), Minecraft Java 26.3 and Fabric.

1. Download the branch ZIP, extract it, and open PowerShell in its `guest-setup` directory. Read `Windows-Setup.ps1` before running it.
2. On a PC without LiquidLauncher, run `.\Windows-Setup.ps1 -InstallLauncher`. Complete the official installer UI. Open LiquidLauncher once to initialise its settings, then quit the launcher and game fully. Microsoft sign-in is yours to complete; never paste your password into chat.
3. Run `.\Windows-Setup.ps1`. This pins the build, enables launcher-managed mods, and copies the bundled OreMine and ScaffoldSlabFix JARs to the persistent 26.3 mod folder. It fetches and checksums [EnchantOracle](https://modrinth.com/mod/enchantoracle/version/26.3) and [ViaFabricPlus 5.1.4](https://modrinth.com/mod/viafabricplus/version/SEqOLZ4C) from Modrinth; it disables the launcher copy of ViaFabricPlus so the two versions cannot conflict. The launcher supplies Baritone, Fabric API and Fabric Language Kotlin dependencies.
4. Reopen LiquidLauncher, confirm Nextgen 0.43.0 and Minecraft 26.3, sign in and launch. Check the game log for loaded mods, mixin or dependency errors. Verify commands in a throwaway single-player world.
5. Keep Windows security and execution policies unchanged. If your policy blocks the script, use the launcher and its custom mod manager manually rather than weakening the policy.

`#oremine diamond` sets and saves `allowBreak`, `mineScanDroppedItems` and `exploreForBlocks`, then mines diamond ore and deepslate diamond ore. `#oremine diamond gold,iron` accepts several groups; `#oremine all` targets all supported ore variants and ancient debris. Use `#stop` to cancel; the settings stay enabled. OreMine defaults to single-player. Do not test on public servers.

For the slab fix, try Scaffold → Technique Normal, AutoBlock Off, SafeWalk Safe, SameY Off, Tower None. Verify each slab height before relying on it. EnchantOracle uses G by default; loading does not establish Paper compatibility.

The script backs up launcher options locally and does not overwrite existing unrelated mods, worlds, or accounts. The options backup can contain local account data; keep it private. Remove the added JARs and restore the backup with the launcher closed to roll back, if no later settings changes need preserving.

Source is in `oremine/` and `slabfix/`. The setup was checked with a temporary PowerShell profile and official JARs, and OreMine was compiled against the exact game/mod binaries. The complete kit still needs a Windows launch and in-game smoke test.
