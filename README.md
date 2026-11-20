# Spell Drop (EE354 final project) - version 1

Letters fall from the top of the VGA screen. Slide the basket to catch the letters of the target word
**in order**. Wrong letter = lose a life. Finish 5 words before the 90 s timer ends to win.

## Play on Mac

From the project folder, run `python3 sim/play.py`. The preview uses Python with Tk and
Icarus Verilog (`iverilog` and `vvp`).

- **Enter** or **Space** starts the game and returns to the title from the end screen.
- **Left / Right** or **A / D** moves the basket. Hold a key to keep moving.
- **R** resets the game. **1 / 2 / 3** selects Easy, Medium, or Hard.

The preview runs `game_logic.v` and the display ROMs at 60 game updates per second. It draws
the screen in a desktop window and advances the random generator at the preview's clock rate.

## Vivado setup
1. New RTL project, part for the Nexys A7 (XC7A100T-1CSG324C, or A7-50T: XC7A50T-1CSG324C).
2. Add design sources: everything in `src/`. Set **spell_drop_top** as top.
3. Add constraints: `constraints/spell_drop.xdc` (replaces the class divider XDC; VGA pins are enabled).
4. Add simulation sources: `sim/tb_game.v` (set as top to run the game-logic tests) and `sim/tb_top.v`.
5. Synthesize, implement, generate bitstream, program. Plug a monitor into the VGA port.

## Controls
| Input | Function |
|---|---|
| BtnL / BtnR | Move basket (hold to keep moving) |
| BtnC | Start / return from WIN or GAME OVER screen |
| Sw[0] | Reset (flip up then down) |
| Sw[2:1] | Difficulty: 00 easy, 01 medium, 10/11 hard |

| Output | Shows |
|---|---|
| Ld[2:0] | Lives |
| Ld[7:4] | Game state (0 START, 1 PICK, 2 PLAY, 3 CORR, 4 WRONG, 5 MISS, 6 WDONE, 7 WIN, 8 OVER) |
| Ld[15:11] | Words completed |
| SSD An7-An6 | Seconds left |
| SSD An4 | Words completed |
| SSD An3-An0 | Score (+1 per correct letter, +5 per word) |

## Difficulty
| | Easy | Medium | Hard |
|---|---|---|---|
| Fall speed (px/frame) | 3 | 4 | 5 |
| Wrong letter | lose a life | lose a life | lose a life and word progress resets |
| Needed letter hits the floor | free | free | lose a life |

Fall speed also rises by 1 px/frame for each completed word.

## Files
- `spell_drop_top.v` - wiring, input sync, LFSR, SSD/LED mapping
- `game_logic.v` - FSM (START, PICK, PLAY, CORR, WRONG, MISS, WDONE, WIN, OVER), basket, spawner, collision, timer, score, lives
- `vga_sync.v` - 640x480 timing and the once-per-frame tick
- `vga_render.v` - 3-stage pixel pipeline (text, word boxes, falling letter, basket, HUD)
- `font_rom.v`, `word_rom.v`, `msg_rom.v` - generated ROMs (A-Z font, 16 words, screen text)
- `debounce.v`, `ssd_driver.v`

## Tuning knobs
- Word list: `word_rom.v` (3-5 letters each).
- Target words / timer: parameters `TARGET_WORDS`, `START_SECONDS` in `game_logic.v`.
- Fall speed: `base_speed` in `game_logic.v`. Basket speed: `STEP`.
- Chance of a needed letter spawning: the `rnd[7:5] < 3'd4` test (50%); after 2 distractors in a row the next letter is always the needed one.

## Status
Both automated testbenches pass under Icarus Verilog. Hardware testing is pending.
# ee354realproj
