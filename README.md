# pong-swift-demo

A Pong game running on the XIAO ESP32-C6, written in Embedded Swift. You tilt the board to move your paddle; a capped-speed AI plays the other side. The SSD1315 OLED driver, the LSM6DS3 accelerometer reads, and the game logic are all plain Swift with no heap allocation.

📺 **Featured in:** [Embedded Swift on the XIAO ESP32-C6 (YouTube)](https://youtu.be/_YwwTJ3TDpE) — built on the same foundation as [tilt-oled-swift](https://github.com/krass-code/tilt-oled-swift).

## What it is

- Two paddles + ball on a 128×64 monochrome OLED.
- **Player paddle**: rendered on the USB-C side of the board, tilt-controlled (X axis of the LSM6DS3).
- **AI paddle**: opposite side, tracks the ball with a capped speed (beatable).
- Ball bounces off paddles + top/bottom walls; off-screen = reset to centre.
- Centre dashed line, classic arcade aesthetic.
- No game-over state — runs forever.

## Hardware

- [XIAO ESP32-C6](https://www.seeedstudio.com/Seeed-Studio-XIAO-ESP32C6-p-5884.html) (Seeed Studio).
- [Grove Base for XIAO](https://www.seeedstudio.com/Grove-Shield-for-Seeeduino-XIAO-p-4621.html).
- [Grove OLED Display 0.96" (SSD1315)](https://www.seeedstudio.com/Grove-OLED-Display-0-96-SSD1315-p-4294.html) on I²C.
- [Grove 6-Axis Accelerometer & Gyroscope (LSM6DS3)](https://www.seeedstudio.com/Grove-6-Axis-Accelerometer-Gyroscope.html) on I²C.
- I²C pins: SDA = GPIO 22, SCL = GPIO 23.
- OLED address: 0x3C. Accelerometer address: 0x6A.

## How to build

From a fresh shell, in the project root:

```
source env.sh
idf.py set-target esp32c6
idf.py menuconfig    # set Channel for console output → USB Serial/JTAG Controller
idf.py -p /dev/cu.usbmodem14401 flash monitor
```

The `-p` port will differ on your machine; run `ls /dev/cu.usbmodem*` to find it.

## File structure

```
pong-swift-demo/
├── env.sh                       # source this in every shell
├── CMakeLists.txt
├── sdkconfig                    # checked-in project config
├── README.md
└── main/
    ├── CMakeLists.txt
    ├── BridgingHeader.h         # ESP-IDF C headers for Swift
    ├── idf_component.yml        # depends on espressif/idf_swift
    ├── Main.swift               # game loop: read sensor, update, render
    ├── I2CBus.swift             # I2CBus + I2CDevice — generic I²C wrappers
    ├── SSD1315.swift            # OLED API: fill, setPixel, drawRect, present
    ├── SSD1315+Init.swift       # init sequence
    ├── LSM6DS3.swift            # accelerometer wrapper: init + read()
    ├── Button.swift             # XIAO user button on GPIO 9 (unused by gameplay)
    └── PongGame.swift           # game state, AI, physics, rendering
```

## Tuning knobs (top of `PongGame.swift`)

- `paddleHeight = 14`
- `paddleSpeed = 1.5` (AI cap; lower = easier)
- `ballSize = 3`
- `initialBallSpeed = 1.2`

## Key technical points worth remembering

### Grove SSD1315 panel needs explicit column-window setting

The Grove OLED apparently has a column offset that shifts the displayed pixels left or right depending on segment remap. The fix is to send the explicit column-address (`0x21`) and page-address (`0x22`) commands at the start of every `present()` call. Without this, segment remap `0xA0` and `0xA1` each show different one-third blank areas.

With explicit windowing, `0xA1` (standard orientation) fills the panel correctly. This is the same fix as the canonical SSD1306 Adafruit driver uses.

### `drawRect` is page-alignment-free

`drawRect` sets pixels one at a time, so paddles and the ball move smoothly at any Y. (A page-aligned `blit`, by contrast, only works when Y is a multiple of 8 — fine for a static sprite, awkward for smooth vertical motion.)

## License

MIT — see [LICENSE](LICENSE).
