# SpellPlot

Standalone spell throughput vs. resource-efficiency scatter plot for **World of Warcraft Forever (`1.60.1` / Interface `16001`)**, covering all 9 classes with zero external library dependencies and zero in-combat overhead.

## Design Philosophy

- **Out-of-combat static evaluation:** Stats, talents, gear, and persistent pre-combat auras are snapshotted out of combat only. Live combat procs are never polled or averaged in as opaque flat discounts.
- **Explicit conditional variants:** High-signal, priority-flipping states (e.g. Nature's Grace, Eclipse, Rend and Tear, Shatter, Arcane Blast 0-4 stacks, Soul Siphon, Poisoned Mutilate, Riptide Chain Heal, Infusion of Light, Boundless Light, Renewed Hope) are plotted as separate toggleable points rather than hidden averages.
- **Transparent assumptions:** Every tab includes an info (`i`) button detailing the exact model assumptions, baked-in passive effects (Ignite, Divine Aegis, Illumination, Master of Elements, Lightning Overload), and intentionally omitted procs.
- **Empirically verified on Forever 1.60.1:** Class formulas, downranking rules, periodic/channeled crits, armor mitigation, and Forever-specific scaling have been audited against live 1.60.1 combat logs and Warcraft Logs reports (see `VERIFICATION_GAPS.txt` for the full audit trail).

## Features

- Interactive **HPS/DPS vs. HPM/DPM/DPE/DPR** scatter plot across all learned spell ranks (Mana, Rage, and Energy tabs where applicable)
- Built-in **Settings** tab for per-spell AoE target counts, overhealing assumptions, target level (`+0` to `+3 Boss`), raid armor shred, raid-wide target debuffs (`Amplify Magic`, `Curse of the Elements`, `Judgement of the Crusader`, `Hunter's Mark`), and session-only manual stat adjustments (with live Forever buff reference tooltips and active-override guardrails)
- Native **Addon Compartment** button, draggable **minimap button**, keybinding (`SpellPlot`), and slash commands:
  - `/spellplot` or `/splot` — toggle window
  - `/splot heal` | `dmg` | `rage` | `energy` — jump directly to a tab
  - `/splot minimap` — show/hide minimap button
  - `/splot refresh` — force stat & dataset refresh out of combat
  - `/splot reset` — reset window position and size

## Installation

Install via **CurseForge** (Project ID `1923789`) or download the latest release zip from [GitHub Releases](https://github.com/Meatchop/Spell-Plot/releases) and extract the `SpellPlot` folder into:

```text
World of Warcraft\_forever_\Interface\AddOns\SpellPlot
```
