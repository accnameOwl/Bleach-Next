# Bleach: NeXt

A modern, ground-up reimagining of the classic BYOND game **Bleach: Souls of Chaos**, written in Dream Maker (DM) and designed to grow alongside the *Bleach* anime through large, story-driven expansions.

> **Status:** Early development / active work in progress
> **Language:** Dream Maker (BYOND) · **Platform:** BYOND 516.1689

> [!NOTE]
> This repository is public mainly so fellow community programmers can look inside and see how the code works. It is shared mostly for educational purposes. If you would like to collaborate, please contact me directly (see [Contact](#contact) below).

---

## About

Bleach: NeXt began as a branch of the old *Souls of Chaos* source, but the codebase has since been rebuilt from scratch. The goal is not to patch legacy code, but to replace it with a cleaner, more maintainable architecture while keeping the spirit of the original game.

This is a solo project. It is published as a showcase of my work with DM and game systems design.

## Goals

- **Modern codebase:** a clean, consistent, and readable rewrite instead of inherited legacy code
- **Modular systems:** features built as self-contained systems that are easy to extend
- **Anime-driven expansions:** content released in large arcs that follow the *Bleach* storyline
- **Performance-minded design:** avoid the common pitfalls of older BYOND sources

## Features

*(Trim or expand this list to match what is actually implemented.)*

- **Client click handling:** clicks pass through a type-validation layer (`/turf`, `/mob`, `/obj`, etc.) before any interaction is created, so the world only reacts to valid targets
- **Spell and ability system:** abilities are driven by the click system, creating interactions between the player's mob and the world
- **Aura system:** equipment (`/item`) can grant auras through a `grant_auras` list, and mobs apply or remove them with `apply_aura()` / `remove_aura()`
- **Combat:** realtime combat, using spells from an actionbar. Spells 
- *[Add: combat, progression, races/factions, zanpakuto, etc.]*

## Project Structure


```
Bleach-NeXt/
├── .github/          # Issue templates
├── .vscode/          # Editor settings
├── _defines/         # Global macros and constants
├── code/
│   ├── client/       # Client input and click handling; Interface/ holds login, chat and panel windows
│   ├── core/         # Core systems: combat, spells, AI, movement, JSON data tables
│   │   └── vfx/      # Visual effects (only smoke.dm is built so far)
│   ├── global/       # Global singletons: auction house, JSON library, weak refs
│   ├── mob/
│   │   ├── monster/  # Hostile mobs and bosses
│   │   ├── npc/      # Teachers, story NPCs and services
│   │   ├── player/   # Player mob, connection, saving and admin tools
│   │   └── verbs/    # Race setup and player verbs
│   ├── obj/
│   │   ├── hud/      # HUD objects and buttons
│   │   └── item/     # Equipment and items
│   ├── spells/       # Spell definitions
│   └── *.dm          # Vector and direction helpers, damage text
├── dependencies/
│   ├── html/         # HTML templates
│   ├── js/           # JavaScript for browser windows
│   └── json/         # Data tables: spells, monsters, NPCs, players, config, auction house
├── docs/             # Design notes and tool documentation
├── interface/        # DMF interface files
├── map/              # Map files (.dmm)
├── bleachnext.ico    # Application icon
├── Bleach Next.dm    # World settings
├── publish.bat       # Copies the compiled build into ../Bleach-next_<version> (Windows)
├── publish.sh        # The same, for Linux and macOS
└── README.md
```

Not in git (see `.gitignore`):
- `assets/` and all image files (`.dmi`, `.png`, `.jpg`)
- Build output: `Bleach Next.dmb`, `.rsc`, `.dyn.rsc`, `.int`, and the generated `Bleach Next.dme`
- Runtime folders: `log/`, `saves/`
- `unit test/`, `backup/` and `.zip` archives

## Getting Started

### Requirements

- [BYOND](https://www.byond.com/download/) (Dream Maker and Dream Seeker)

### Running locally

1. Clone the repository:
   ```
   git clone https://github.com/<your-username>/<repo-name>.git
   ```
2. Run `generate_dme.bat` (Windows) or `./generate_dme.sh` (Linux, macOS) to create `Bleach Next.dme`. The `.dme` is generated, not kept in git.
   *(Running vintage with the DreamMaker IDE or staying modern with VSCode along with DM auxtools automatically handles the dme for you.*)
3. Open `Bleach Next.dme` in **Dream Maker**, or the `/Bleach-Next` in VScode.
4. Compile with **Build → Compile** (or press `F5`).
5. Run with **Build → Run** to launch the game in **Dream Seeker**.

### Build tools

| Script | What it does |
|---|---|
| `generate_dme.bat`, `generate_dme.sh` | Writes `Bleach Next.dme` from the project's files. Files that must not be compiled are listed in `EXCLUDE` at the top of both scripts. |
| `publish.bat`, `publish.sh` | Copies the compiled build (`.dmb`, `.rsc`) and the `dependencies`, `docs`, `interface` and `config` folders into `../Bleach-next_<version>`, where `<version>` is `server.build_version` in `dependencies/json/config.json`. Compile first. |

Use the `.bat` files on Windows and the `.sh` files on Linux and macOS; each pair does the same thing. All of them print their usage with `-h` or `--help`.
See [docs/Build tools.md](docs/Build%20tools.md) for details.

## Roadmap

### Systems

- [x] Core click and interaction framework
- [x] Aura and equipment foundation
- [x] Spell framework: projectiles, beams with trails, stuns, knockback, cooldowns and reishi costs
- [x] Data tables: spells, monsters, NPCs and player defaults loaded from `dependencies/json/`
- [ ] Quest system

### Spells

- [x] Hollow: Bala
- [x] Zanpakuto: Getsuga Tensho, Getsuga Tensho (black), Nake
- [x] Hado: #4 Byakurai, #31 Shakkaho, #33 Sokatsui, #63 Raikoho, #90 Kurohitsugi
- [ ] Hado: #88 Hiryugekizokushintenraiho, #91 Senjukotentaiho, #96 Ittokaso, #99 Goryutenmetsu
- [ ] Bakudo: #1 Sai, #39 Enkosen, #61 Rikujokoro, #75 Gochutekkan
- [ ] Shunpo
- [ ] Hollow: Cero, Gran Rey Cero
- [ ] Zanpakuto: Getsuga Jujisho
- [ ] Shikai and Bankai releases
- [ ] Quincy: Ransotengai, Letzt Stil, Vollständig, Sankt Zwinger, Blut

### Classes

- [x] Human (starting race)
- [x] Shinigami: joined through the Shinigami teacher, with Gotei 13 squads
- [x] Quincy: joined through the Quincy Elder
- [ ] Bounto: Rantao (the Bounto teacher) has no dialogue yet
- [ ] Hollow and Arrancar
- [ ] Vaizard: needs conditions and a test to become one

### NPCs

- [x] Shinigami teacher (Kyōraku Akina): introduction and joining a squad
- [x] Quincy Elder (Sōken Ishida): becoming a Quincy
- [x] Services: barber, clothing store, doctor, shopkeepers
- [x] Byakuya Kuchiki: challenge with a one-time reward
- [x] Retsu Unohana: heals the player
- [ ] Teachers with real dialogue: Rantao, Ryūken Ishida, Hirako Shinji, Urahara Kisuke
- [ ] Story NPCs: Sōsuke Aizen, Kaname Tōsen

### Monsters

- [x] Hollows: Demi-Hollow, Hollow, Large Hollow, Menos Grande
- [x] Shinigami: easy, medium, hard, lieutenant, captain
- [x] Arrancar: attack and reiatsu types
- [x] Bosses: Byakuya, Zaraki, Grimmjow, Ulquiorra
- [ ] Vasto Lorde and Quincy: stats are in `monsters.json`, but they still need an icon and AI settings

### Game loop

- [x] Talking to NPCs, with dialogue depending on the player's race
- [x] Choosing a class through its teacher
- [ ] Quests from teachers
- [ ] Training and unlocking spells through teachers
- [ ] Progression into Shikai, Bankai and Vaizard

### Story

- [ ] *[Saga 1 content]*
- [ ] *[Later arcs]*

## About This Repository

This project is developed solo and is not open to outside contributions. Feel free to browse the code, and if you have feedback or questions, reach out via GitHub issues or the contact below.

## Credits & Disclaimer

- Inspired by and branched from **Bleach: Souls of Chaos**, with thanks to the original creators and community.
- *Bleach* is created by **Tite Kubo**. This is an unofficial, non-commercial fan project and is not affiliated with or endorsed by Tite Kubo, Shueisha, or Studio Pierrot.
- Built with [BYOND](https://www.byond.com/).

## Contact

**Owl** · [GitHub](https://github.com/accnameOwl) · [BYOND](https://www.byond.com/members/Tafe) · [Discord](https://discord.gg/6ARU6FcHVQ)|owl5420 · [Email](mailto:owl22819@gmail.com)
