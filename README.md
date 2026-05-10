# Atari Breakout Arcade Game (8086 Assembly)

A classic 16-bit arcade game developed entirely in **8086 Assembly Language**. This project demonstrates low-level hardware interaction, real-time interrupt handling, and VGA graphics rendering without the use of high-level libraries or operating system abstractions.

## 🕹️ Gameplay & Features

* **Classic Mechanics**: Control a paddle at the bottom of the screen to bounce a moving ball and destroy four rows of bricks.
* **Physics Simulation**: Real-time ball physics supporting 45° and 90° bounce angles with collision detection for bricks, walls, and the paddle.
* **Real-Time Controls**: Smooth paddle movement achieved through custom keyboard interrupt handling.
* **Visual Interface**: Character-based VGA display output utilizing BIOS and DOS interrupt services.
* **Audio Feedback**: Integrated notification tones via PC speaker interrupts for brick collisions, paddle hits, and life losses.
* **Game Management**: Dynamic scoring system, life tracking (3 lives), and state management (Welcome Screen, Win, and Game Over).

## 🛠️ Technical Implementation

* **Language**: 8086 Assembly (Intel Syntax)
* **Display Mode**: Character-based VGA output via `INT 10h`.
* **Interrupt Handling**:
    * **Keyboard (`INT 09h`)**: Hooked to allow for non-blocking, real-time paddle movement.
    * **Timer (`INT 1Ch`)**: Used for consistent game loop timing and ball movement.
    * **Speaker**: Controlled via `Port 61h` for audio notifications.
* **Memory Management**: Direct manipulation of video memory and stack segments.

## ⌨️ Controls

| Key | Action |
| :--- | :--- |
| **Enter** | Start Game (from Welcome Screen) |
| **Left Arrow** | Move Paddle Left |
| **Right Arrow** | Move Paddle Right |
| **Esc** | Exit Game |

## 🚀 How to Run

To run this 16-bit program on a modern operating system, you will need **DOSBox** and an assembler like **NASM** or **MASM**.

1.  **Install DOSBox**: Download from [dosbox.com](https://www.dosbox.com/).
2.  **Assemble the Code**:
    ```bash
    nasm -f bin breakout.asm -o breakout.com
    ```
3.  **Run in DOSBox**:
    * Open DOSBox.
    * Mount your project folder: `mount c C:\path\to\project`
    * Switch to drive: `c:`
    * Run the executable: `breakout.com`

## 📂 Project Structure

* `Project.asm`: Core source code containing game logic and interrupt routines.
* `Project.com`: Compiled executable.
* `documentation/`: Includes logic flowcharts and interrupt usage details.

---
**Developed as a COAL Lab Semester Project at FAST-NUCES.**
