#!/usr/bin/env python3
"""Play Spell Drop with the Verilog game logic and a Tk display."""

from dataclasses import dataclass
from pathlib import Path
import subprocess
import tempfile
import time
import tkinter as tk
from tkinter import messagebox


ROOT = Path(__file__).resolve().parents[1]
FRAME_TIME = 1 / 60
DIFFICULTIES = ("Easy", "Medium", "Hard")
BACKGROUND = "#113322"
GOLD = "#ffdd33"
RED = "#ff3333"


@dataclass(frozen=True)
class Frame:
    state: int
    basket_x: int
    letter_x: int
    letter_y: int
    letter_code: int
    letter_active: int
    letter_index: int
    lives: int
    seconds: int
    flash: int
    score: int
    words_done: int
    target_length: int
    target: tuple[int, ...]
    message: tuple[int, ...]


class Simulator:
    def __init__(self, process):
        self.process = process
        self.font = {}
        while (line := self.read_line()) != "READY":
            tag, code, row, bits = line.split()
            if tag != "FONT":
                raise RuntimeError(f"Unexpected simulator output: {line}")
            self.font[int(code), int(row)] = int(bits)

    def read_line(self):
        line = self.process.stdout.readline()
        if not line:
            raise RuntimeError("The Verilog simulator stopped responding.")
        return line.strip()

    def step(self, reset=0, left=0, right=0, start=0, difficulty=0):
        self.process.stdin.write(f"{reset} {left} {right} {start} {difficulty}\n")
        self.process.stdin.flush()
        tag, *fields = self.read_line().split()
        if tag != "FRAME" or len(fields) != 38:
            raise RuntimeError("The Verilog simulator returned an invalid frame.")
        values = tuple(map(int, fields))
        return Frame(*values[:13], values[13:18], values[18:])


class GameWindow:
    def __init__(self, window, simulator):
        self.window = window
        self.simulator = simulator
        self.held_keys = set()
        self.start = self.reset = 0
        self.difficulty = 0
        self.glyphs = {}
        self.last_frame = None

        window.title("Spell Drop")
        window.resizable(False, False)
        panel = tk.Frame(window, bg="#101f17")
        panel.pack(fill="both", expand=True)
        self.stats = tk.Label(panel, bg="#101f17", fg="#ffffff", font=("TkDefaultFont", 13))
        self.stats.pack(fill="x", pady=8)
        self.screen = tk.Canvas(panel, width=640, height=480, bg=BACKGROUND, highlightthickness=0)
        self.screen.pack()
        tk.Label(
            panel, bg="#101f17", fg="#ffffff", pady=9,
            text="← / →  Move     Enter / Space  Start     R  Reset     1 / 2 / 3  Difficulty",
        ).pack(fill="x")

        window.bind("<KeyPress>", self.key_down)
        window.bind("<KeyRelease>", self.key_up)
        window.bind("<FocusOut>", self.clear_keys)
        self.screen.bind("<Button-1>", lambda event: self.screen.focus_set())
        self.screen.focus_set()
        self.deadline = time.monotonic()
        self.tick()

    def key_down(self, event):
        key = event.keysym.lower()
        if key in self.held_keys:
            return
        self.held_keys.add(key)
        if key in {"return", "kp_enter", "space"}:
            self.start = 1
        elif key == "r":
            self.reset = 1
        elif key in {"1", "2", "3"}:
            self.difficulty = int(key) - 1
            self.last_frame = None

    def key_up(self, event):
        self.held_keys.discard(event.keysym.lower())

    def clear_keys(self, event):
        self.held_keys.clear()

    def tick(self):
        try:
            frame = self.simulator.step(
                reset=self.reset,
                left=int(bool(self.held_keys & {"left", "a"})),
                right=int(bool(self.held_keys & {"right", "d"})),
                start=self.start,
                difficulty=self.difficulty,
            )
        except (OSError, RuntimeError, ValueError) as error:
            messagebox.showerror("Spell Drop", str(error), parent=self.window)
            self.window.destroy()
            return
        self.start = self.reset = 0
        if frame != self.last_frame:
            self.draw(frame)
            self.last_frame = frame

        self.deadline += FRAME_TIME
        remaining = self.deadline - time.monotonic()
        if remaining < -FRAME_TIME:
            self.deadline = time.monotonic()
        self.window.after(max(0, round(remaining * 1000)), self.tick)

    def rectangle(self, x, y, width, height, color):
        self.screen.create_rectangle(x, y, x + width, y + height, fill=color, width=0)

    def glyph(self, code, x, y, color):
        rows = tuple(self.simulator.font[code, row] for row in range(8))
        if not any(rows):
            return
        key = (code, color)
        if key not in self.glyphs:
            image = tk.PhotoImage(master=self.screen, width=32, height=32)
            for row, bits in enumerate(rows):
                for col in range(8):
                    if bits & (0x80 >> col):
                        image.put(color, to=(col * 4, row * 4, col * 4 + 4, row * 4 + 4))
            self.glyphs[key] = image
        self.screen.create_image(x, y, image=self.glyphs[key], anchor="nw")

    def draw(self, frame):
        self.screen.delete("all")
        self.rectangle(0, 464, 640, 16, "#774422")
        if frame.state != 0:
            self.rectangle(400, 28, 180, 8, "#335555")
            if frame.seconds:
                fill = RED if frame.seconds <= 15 else "#44cc88"
                self.rectangle(400, 28, min(frame.seconds * 2, 180), 8, fill)
            for life in range(3):
                self.rectangle(400 + life * 30, 52, 20, 20, RED if life < frame.lives else "#333333")
            self.rectangle(frame.basket_x, 432, 80, 16, RED if frame.flash else "#ddaa55")
            for index, code in enumerate(frame.target[:frame.target_length]):
                color = GOLD if index < frame.letter_index else "#778888"
                if index == frame.letter_index:
                    color = "#ffffff"
                self.glyph(code, 32 + index * 64, 24, color)
        if frame.letter_active:
            self.glyph(frame.letter_code, frame.letter_x, frame.letter_y, "#66ffff")
        if frame.state in {0, 7, 8}:
            for index, code in enumerate(frame.message):
                self.glyph(code, 160 + index % 10 * 32, 160 + index // 10 * 96, GOLD)

        difficulty = DIFFICULTIES[self.difficulty]
        if frame.state == 0:
            self.stats.config(text=f"{difficulty}     Catch the letters of each word in order")
        else:
            self.stats.config(text=(
                f"{difficulty}     {frame.seconds}s left     Words {frame.words_done}     Score {frame.score}"
            ))


def main():
    try:
        with tempfile.TemporaryDirectory(prefix="spell-drop-") as build:
            executable = Path(build) / "play.vvp"
            sources = sorted((ROOT / "src").glob("*.v"))
            subprocess.run(
                ["iverilog", "-g2012", "-s", "tb_play", "-o", executable,
                 ROOT / "sim" / "tb_play.v", *sources],
                check=True,
            )
            with subprocess.Popen(
                ["vvp", executable], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True,
            ) as process:
                try:
                    simulator = Simulator(process)
                    window = tk.Tk()
                    GameWindow(window, simulator)
                    window.mainloop()
                finally:
                    process.stdin.close()
    except FileNotFoundError as error:
        raise SystemExit(f"Required command unavailable: {error.filename}. Install Icarus Verilog.") from error
    except subprocess.CalledProcessError as error:
        raise SystemExit(f"Could not compile the Verilog preview (exit {error.returncode}).") from error
    except (RuntimeError, ValueError, tk.TclError) as error:
        raise SystemExit(f"Could not start Spell Drop: {error}") from error


if __name__ == "__main__":
    main()
