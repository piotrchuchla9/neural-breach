# NEURAL BREACH — Asset Requirements
**Viewport:** 720 × 1280 px (portrait)  
**Format:** PNG with alpha transparency unless noted  
**Style:** Cyberpunk neon — dark backgrounds (near-black), glowing neon outlines, no gradients unless subtle, flat-shaded polygons OK  
**Palette:** black/near-black base + neon cyan `#00FFE0`, neon green `#33FF66`, neon orange `#FF6600`, neon purple `#CC22FF`, neon gold `#FFDD00`, neon pink `#FF1466`, neon blue `#22BBFF`

---

## 1. BACKGROUNDS

All full-screen, 720 × 1280 px. Dark base with subtle neon grid lines (80 px spacing) drawn over the top in code — so keep backgrounds mostly dark with atmosphere only.

| File | Screen | Accent Color | Notes |
|------|---------|-------------|-------|
| `assets/bg/bg_battle.png` | Main battle | cyan `#00FFE0` | Enemy zone (top ~300px) vs peg field (middle ~700px) vs launch zone (bottom ~200px); circuit-board pattern or data-stream lines |
| `assets/bg/bg_map.png` | Map / path select | green `#33FF66` | Vertical scrollable node graph background; matrix-rain or network topology feel |
| `assets/bg/bg_shop.png` | Black Market shop | gold `#FFDD00` | Black market / underground server room vibe; yellow neon |
| `assets/bg/bg_rest.png` | Rest Node | cyan `#00FF99` | Safe zone, server room with green health indicators |
| `assets/bg/bg_reward.png` | Reward / program pick | cyan `#00FFE0` | Data transfer / download animation feel |
| `assets/bg/bg_mystery.png` | Mystery / anomaly | purple `#9933FF` | Glitchy, corrupted data, static noise |
| `assets/bg/bg_deck.png` | Deck viewer | blue `#2266FF` | Clean data grid, holographic shelf |
| `assets/bg/bg_end_win.png` | End screen (victory) | gold `#FFDD00` | System breach successful, bright neon burst |
| `assets/bg/bg_end_lose.png` | End screen (defeat) | red `#FF2222` | System failure, red error screen, corrupted |

---

## 2. ENEMY SPRITES

Drawn at center `(360, 130)` in battle. Body radius = 55 px. Sprite should be the body only — HP bar is drawn by code above the sprite.

**Sprite size: 160 × 160 px** (body centered, leave ~20 px glow padding on all sides)

Each enemy has a **shape** and **neon color**. Reference shape descriptions below.

### Shape Library (reusable silhouettes)
| Shape | Description |
|-------|-------------|
| `hex` | Regular hexagon, flat-top, slightly chunky — feels armored/solid |
| `diamond` | Vertical rhombus, taller than wide (0.68 width ratio) — feels fast/agile |
| `ring` | Hollow circle with 3 concentric inner rings — feels ethereal/pulsing |
| `star` | 16-point star alternating full radius and 0.48× inner — feels boss/dangerous |

### Enemy Files
| File | Name | Shape | Color | Pattern | Flavor |
|------|------|-------|-------|---------|--------|
| `assets/enemies/grunt.png` | GRUNT.exe | hex | `#5900A0` dark purple | basic ATK | soldier drone, basic armor plating |
| `assets/enemies/scanner.png` | SCANNER.exe | diamond | `#0D8FE5` blue | double ATK | fast scanner probe, two attack ports |
| `assets/enemies/worm.png` | WORM.exe | diamond | `#CC8A00` amber | charge up | charging worm, glowing charge indicator |
| `assets/enemies/proxy.png` | PROXY.exe | hex | `#1AA68C` teal | basic+armor | armored proxy with thick outer ring |
| `assets/enemies/phantom.png` | PHANTOM.exe | ring | `#7219BF` violet | regen | ghost-like phantom with regen aura |
| `assets/enemies/rootkit.png` | ROOTKIT.exe | hex | `#D91A26` red | charge up | aggressive rootkit, cracked hex face |
| `assets/enemies/daemon.png` | DAEMON.exe | hex | `#D91414` crimson | charge up | daemon process, fire-red glow |
| `assets/enemies/sentinel.png` | SENTINEL.exe | ring | `#14BF59` green | regen | sentinel guardian with healing ring |
| `assets/enemies/bastion.png` | BASTION.exe | hex | `#3366BF` steel blue | basic+armor | fortified bastion, thick armor band |
| `assets/enemies/specter.png` | SPECTER.exe | diamond | `#E54DB3` pink | burst | specter with burst-fire ports |
| `assets/enemies/core.png` | CORE.sys (BOSS) | star | `#FF0D59` hot pink | phase boss | 3-phase boss — use 3 color variants (phase1: pink, phase2: orange `#FF6100`, phase3: red `#FF0D0D`) |

**Boss note:** CORE.sys changes color at 60% HP (phase 2, orange) and 30% HP (phase 3, red). Provide 3 files: `core_p1.png`, `core_p2.png`, `core_p3.png` — or one file and code will modulate color.

**Inner glow detail:** Each enemy has a small inner circle (drawn by code). Sprite should show only the outer body, inner details are optional decorative.

---

## 3. PEG SPRITES

Pegs sit in a 7-row grid. `RADIUS = 16 px`. Sprite centered on peg position.

**Sprite size: 64 × 64 px** (leave ~16 px for glow/effect padding)

| File | Type | Color | Behavior | Visual Notes |
|------|------|-------|----------|-------------|
| `assets/pegs/peg_normal.png` | normal | cyan `#00B5D8` | Stays, multi-hit | Simple glowing circle, highlight dot top-left |
| `assets/pegs/peg_gold.png` | gold ×2.5 | gold `#FFD700` | Stays, multiplies damage | Gold circle with 8 short rays radiating outward |
| `assets/pegs/peg_bomb.png` | bomb ×4 | red `#FF4000` | Self-destructs on hit | Red circle with 8 rotating spike lines, danger feel |
| `assets/pegs/peg_thorn.png` | thorn (harms player) | purple `#CC14D9` | Stays, deals 5 dmg to player | Purple circle with 6 triangular thorns around edge |
| `assets/pegs/peg_amplify.png` | amplify +15 flat | cyan `#00FFCC` | Self-destructs on hit | Cyan circle with 4 cross/plus arms extending outward |

**Hit state:** When hit, code tweens scale 1.0→1.55→1.0 (pop animation) and flashes. No separate hit sprite needed — the base sprite will be scaled by code.

**Destroyed state:** Bomb and amplify shrink to 0 and vanish via code tween — no asset needed for that.

---

## 4. IMPULSE / BALL

The projectile fired by the player. `RADIUS = 12 px`. Code draws a trail behind it.

**Sprite size: 48 × 48 px**

| File | Notes |
|------|-------|
| `assets/impulse/ball_base.png` | White/neutral glowing ball, centered, with specular highlight at (-3, -4). Code modulates color per program (13 different colors). Keep it white so color multiplication works correctly. |

Trail is drawn procedurally by code (fading line segments) — no trail asset needed.

---

## 5. PROGRAMS / CARD ART

Cards shown in bottom bar during battle (`CARD_W` = 200 px, `CARD_H` = 78 px). Card art fills the top area.

**Art size: 180 × 50 px** (top portion of card, above stat lines)

Cards also shown larger in Shop (195 × 240 px) and Rest/Deck screens (165 × 200 px). Art is scaled to fit.

| File | Program | Color | Art Theme |
|------|---------|-------|-----------|
| `assets/cards/card_ricochet.png` | RICOCHET.exe | cyan `#00FFC8` | Bouncing ball path, zigzag lines |
| `assets/cards/card_drill.png` | DRILL.exe | orange `#FF6600` | Drilling cone/spiral, heavy impact |
| `assets/cards/card_fork.png` | FORK.exe | gold `#FFE600` | Ball splitting into two paths |
| `assets/cards/card_sniper.png` | SNIPER.exe | purple `#D91AFF` | Crosshair / targeting reticle, long beam |
| `assets/cards/card_pulse.png` | PULSE.exe | light blue `#1AB8FF` | Bouncy wave, many reflections |
| `assets/cards/card_hammer.png` | HAMMER.exe | orange `#FF8C00` | Heavy hammer impact, downward force |
| `assets/cards/card_volt.png` | VOLT.exe | cyan-blue `#4DE5FF` | Lightning bolt, balanced arcs |
| `assets/cards/card_nova.png` | NOVA.exe | pink-red `#FF3399` | Explosion nova burst, high gravity drop |
| `assets/cards/card_chain.png` | CHAIN.exe | yellow `#E5D900` | Chain links, rapid-fire multi-hit |
| `assets/cards/card_scatter.png` | SCATTER.exe | green `#66FF4D` | Ball splitting into 3 paths |
| `assets/cards/card_virus.png` | VIRUS.exe | orange-red `#FF7200` | Biohazard symbol, flame/burn trails |
| `assets/cards/card_cryo.png` | CRYO.exe | ice blue `#40BFFF` | Ice crystals, freeze effect, snowflake |
| `assets/cards/card_static.png` | STATIC.exe | purple-gray `#9980FF` | Static noise, slow/interference waves |

---

## 6. MAP NODE ICONS

Shown inside map node circles (`NODE_R = 26 px`, `BOSS_R = 36 px`). Text label is drawn by code over the top.

**Icon size: 40 × 40 px** (for normal nodes), **56 × 56 px** (for boss node)

| File | Type | Color | Icon Concept |
|------|------|-------|-------------|
| `assets/map/node_combat.png` | ATK combat | orange `#FF6600` | Crossed swords or targeting reticle |
| `assets/map/node_rest.png` | REST | green `#33E54D` | Cross / heart / shield |
| `assets/map/node_elite.png` | ELIT elite | purple `#CC00FF` | Diamond / skull with crown |
| `assets/map/node_shop.png` | SHOP | gold `#FFD700` | Coin / shopping cart / terminal |
| `assets/map/node_mystery.png` | ??? mystery | purple `#8833FF` | Question mark / eye |
| `assets/map/node_boss.png` | BOSS | pink-red `#FF1466` | Skull / corrupted star / warning triangle |

Current player position is highlighted by code with a pulsing ring — no asset needed.

---

## 7. RELIC ICONS

Shown as small chips in the bottom bar of MapScreen and during battle HUD. Currently drawn as colored rectangles with abbreviated ID text.

**Icon size: 48 × 48 px** — rendered at 24 × 14 px in HUD (very small), but higher res for detail views.

| File | Relic | Color | Concept |
|------|-------|-------|---------|
| `assets/relics/relic_overclock.png` | OVERCLOCK.dat | gold `#FFD700` | CPU chip with speed lines |
| `assets/relics/relic_firewall.png` | FIREWALL.dat | blue `#1AB3FF` | Shield with flame |
| `assets/relics/relic_hardened.png` | HARDENED.dat | steel `#8080BF` | Armor plate / steel plate |
| `assets/relics/relic_cache.png` | CACHE.dat | green `#00FF99` | RAM chip / memory module |
| `assets/relics/relic_defrag.png` | DEFRAG.dat | green `#33E54D` | Hard drive with health cross |
| `assets/relics/relic_amplifier.png` | AMPLIFIER.dat | orange `#FF7200` | Signal amplifier / antenna |
| `assets/relics/relic_exploit.png` | EXPLOIT.dat | purple `#D91AFF` | Code injection needle / bug |
| `assets/relics/relic_buffer.png` | BUFFER.dat | pink `#FF6680` | Heart with + symbol, HP boost |
| `assets/relics/relic_scavenger.png` | SCAVENGER.dat | green `#40F270` | Magnet / harvest symbol |
| `assets/relics/relic_nullifier.png` | NULLIFIER.dat | blue `#3399FF` | Null/void circle, 0 symbol |
| `assets/relics/relic_resonance.png` | RESONANCE.dat | lime `#8CFF33` | Fork split with bonus arrows |
| `assets/relics/relic_chip.png` | CHIP.dat | gold `#FFB81A` | Microchip / circuit node |
| `assets/relics/relic_aegis.png` | AEGIS.dat | ice `#B3D9FF` | Shield/aegis symbol, first-hit block |
| `assets/relics/relic_momentum.png` | MOMENTUM.dat | orange `#FF8033` | Arrow gaining speed / boost symbol |

---

## 8. UI ELEMENTS

### 8a. Player HP Bar (battle screen)
Currently drawn procedurally. Could replace with:

| File | Size | Notes |
|------|------|-------|
| `assets/ui/hp_bar_bg.png` | 280 × 28 px | Dark container for HP bar |
| `assets/ui/hp_bar_fill.png` | 280 × 28 px | Green fill, tinted red when low — or just use color modulation |
| `assets/ui/hp_bar_border.png` | 280 × 28 px | Neon green border frame |

### 8b. Aim Line / Reticle
| File | Size | Notes |
|------|------|-------|
| `assets/ui/aim_dot.png` | 24 × 24 px | Small dot drawn along aim trajectory (code draws dashed line) |
| `assets/ui/aim_reticle.png` | 48 × 48 px | Crosshair at aim target point, neon cyan |

### 8c. Screen Transitions
| File | Size | Notes |
|------|------|-------|
| `assets/ui/transition_overlay.png` | 720 × 1280 px | Solid black or animated scan-line, used by Transition.gd fade |

### 8d. Damage Number Font
Currently uses `ThemeDB.fallback_font`. For custom look:
| File | Notes |
|------|-------|
| `assets/fonts/damage_font.ttf` | Monospace/pixel cyberpunk font for damage numbers (e.g., "Share Tech Mono", "VT323", "Orbitron") — 24–48 pt |
| `assets/fonts/ui_font.ttf` | Same or similar font for all UI labels |

### 8e. Shield Indicator
| File | Size | Notes |
|------|------|-------|
| `assets/ui/shield_icon.png` | 40 × 40 px | Blue shield icon shown in battle HUD when NULLIFIER relic active |

### 8f. AMP Indicator
| File | Size | Notes |
|------|------|-------|
| `assets/ui/amp_icon.png` | 32 × 32 px | Cyan + symbol, shown top-right in battle when amplify bonus active |

---

## 9. PARTICLE / EFFECT SPRITES

Currently all procedural (`_sparks` array draws small dots). Can replace with:

| File | Size | Notes |
|------|------|-------|
| `assets/fx/spark.png` | 8 × 8 px | Single glowing dot/spark particle, white with cyan glow |
| `assets/fx/hit_ring.png` | 64 × 64 px | Expanding ring for peg hit — white circle outline, transparent center |
| `assets/fx/explosion.png` | 96 × 96 px | Bomb peg explosion burst sprite |
| `assets/fx/freeze_crystal.png` | 48 × 48 px | Ice crystal shard for freeze effect |
| `assets/fx/burn_ember.png` | 12 × 12 px | Small flame ember particle for burn effect |

---

## 10. SUMMARY — FILE COUNT

| Category | Count | Total Size |
|----------|-------|-----------|
| Backgrounds | 9 | 720×1280 each |
| Enemies | 11 (+2 boss variants) | 160×160 each |
| Pegs | 5 | 64×64 each |
| Ball | 1 | 48×48 |
| Card art | 13 | 180×50 each |
| Map nodes | 6 | 40×40 / 56×56 |
| Relics | 14 | 48×48 each |
| UI elements | ~10 | varies |
| Effects | 5 | varies |
| **TOTAL** | **~76 files** | |

---

## 11. INTEGRATION NOTES

When you hand back the assets, these code changes will be made automatically:

1. **Backgrounds:** Replace `draw_rect(Rect2(0,0,720,1280), dark_color)` with `draw_texture(preload("res://assets/bg/bg_X.png"), Vector2.ZERO)` in each screen's `_draw()`. Grid lines stay drawn on top.

2. **Enemy sprites:** Add `Sprite2D` child to `Enemy.tscn`, load texture via `configure()`, set modulate for color. Keep procedural HP bar, status rings, and intent text drawn via `_draw()`.

3. **Pegs:** Add `Sprite2D` child to `Peg.tscn`, load texture by type in `set_type()`. Keep scale tween and glow drawn procedurally on top.

4. **Ball:** Add `Sprite2D` to `Impulse.tscn`, set modulate to `_program_color`. Keep trail drawn via `_draw()`.

5. **Cards:** Draw card art texture at top of each card rect in `ShopScreen._draw()`, `RestScreen._draw()`, `Main._create_card_ui()`.

6. **Map nodes / Relics / UI:** `draw_texture_rect()` calls inside respective `_draw()` methods.

7. **Fonts:** Load via `ResourceLoader.load("res://assets/fonts/ui_font.ttf")` and pass to all `draw_string()` calls instead of `ThemeDB.fallback_font`.

---

## 12. QUICK-START PRIORITY ORDER

If generating assets in batches, prioritize:

1. **Enemy sprites** (11 files) — biggest visual impact during gameplay
2. **Backgrounds** (9 files) — second biggest, affects all screens  
3. **Pegs** (5 files) — core gameplay element, seen every battle
4. **Card art** (13 files) — visible in all deck management screens
5. **Relics** (14 files) — small but used across many screens
6. **Map nodes** (6 files) — map screen polish
7. **UI elements + fonts** — final polish pass
