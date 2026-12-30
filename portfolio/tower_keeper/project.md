---
Cover: assets/cover.png
Title: Tower Keeper
Status: Finished
Description: Tower defense roguelike made for the Brainless Game Jam
Tags: Game; Game Jam; Team; Godot;
Tools: Godot Engine;
Platforms: Windows; Linux;
Stores: https://team-fihs.itch.io/tower-keeper;
---

Tower Keeper was my last game jam project on 2026. And was probably the worst so far. It was a game for the [Brainless Game Jam](https://itch.io/jam/brainless-game-jam).

On this jam, the Team Fihs was back together to make a game again, this jam was longer than the first, around 2 weeks of jam. Sadly it went right after a series of exams that I had, so I went on the jam with less energy. The first week of jam was mostly planning, game design, some art research and small systems being done.

Half of the jam was we fighting with big textures. We wanted the game to be exported to the web, but most of the web browsers limit textures to 4096x4096, and we had textures with 6400x3600, which when also gets loaded into the memory, makes big use of the VRAM (without counting our uncompressed textures like normals).

![Example of one of the big textures on the repository](assets/screenshots/textures.png)

I managed to fix the issue by doing texture streaming. I stopped Godot from loading the texture to the memory, and instead, I get the viewport size data and add margins, then load just the visible region. I've added multi-threading to the system and additional region rendering to avoid seeing the map blurry when moving fast.

Differently from the first game jam and other game jams that I've joined before, we made playtesting. We called some friends and asked them to play the game. But on that, we discovered a big problem of the web build of the game.

Web browsers doesn't allow multi-threading for web pages, only async. The game completely disables multi-threading on web build, but for some reason, the game kept crashing when the hardware had more than 2 cores/threads on the CPU. The engine for some reason kept firing the multi-threaded renderer, maybe a internal bug of the engine, but that meant that most of powerful computers wouldn't be a able to run the game. We tried to fix the problem a lot, but it always kept breaking. Not every browser has the same issue too, I managed to run the game on Ladybird for example, but not on Firefox.

All the stress of the post exams, with many stuff that broke on the end of the jam, made us almost burn out. This project was really cool, but was really stressing for the crazy objective of simulating 3D on 2D environment,
