// Pong-style demo for the SSD1315 OLED.
//
// Left paddle: player, tilt-controlled via accelerometer X axis.
// Right paddle: AI, tracks the ball with a capped speed (beatable).
// Ball: bounces off paddles + top/bottom walls. Off-screen = reset to centre.
// No game-over state — runs forever.

struct PongGame {
  static let screenWidth = SSD1315.width    // 128
  static let screenHeight = SSD1315.height  // 64

  static let paddleWidth: Int = 3
  static let paddleHeight: Int = 14
  static let paddleSpeed: Float = 1.5       // AI top speed (px/tick)

  static let ballSize: Int = 3
  static let initialBallSpeed: Float = 1.2

  // Margins from screen edges.
  // With the SSD1315 0xA1 segment remap, the OLED renders firmware column 0
  // at the end of the board farthest from USB-C. We want the PLAYER paddle
  // on the USB-C side (where your hand naturally rests when holding the
  // board), so the player goes at high X and the AI goes at low X.
  static let aiPaddleX: Int = 4
  static var playerPaddleX: Int { screenWidth - paddleWidth - 4 }

  // State.
  var aiPaddleY: Float
  var playerPaddleY: Float

  var ballX: Float
  var ballY: Float
  var ballVX: Float
  var ballVY: Float

  var rngSeed: UInt32 = 0xDEAD_BEEF

  init() {
    aiPaddleY = Float(Self.screenHeight - Self.paddleHeight) / 2
    playerPaddleY = Float(Self.screenHeight - Self.paddleHeight) / 2
    ballX = Float(Self.screenWidth / 2)
    ballY = Float(Self.screenHeight / 2)
    ballVX = Self.initialBallSpeed
    ballVY = Self.initialBallSpeed * 0.6
  }

  mutating func nextRandom() -> UInt32 {
    var x = rngSeed
    x ^= x << 13
    x ^= x >> 17
    x ^= x << 5
    rngSeed = x
    return x
  }

  mutating func resetBall(toAI: Bool) {
    ballX = Float(Self.screenWidth / 2)
    ballY = Float(Self.screenHeight / 2)
    let r = nextRandom()
    let yKick = (Float(r & 0xFF) / 255.0 - 0.5) * 1.2   // -0.6 to +0.6
    ballVX = toAI ? -Self.initialBallSpeed : Self.initialBallSpeed
    ballVY = yKick
  }

  mutating func update(tiltX: Float) {
    // ---- Player paddle (high-X side, USB-C end): tilt-controlled.
    let paddleRange = Float(Self.screenHeight - Self.paddleHeight) / 2
    let paddleCentre = Float(Self.screenHeight - Self.paddleHeight) / 2
    var clamped = tiltX
    if clamped > 1.0 { clamped = 1.0 }
    if clamped < -1.0 { clamped = -1.0 }
    playerPaddleY = paddleCentre - clamped * paddleRange
    if playerPaddleY < 0 { playerPaddleY = 0 }
    if playerPaddleY > Float(Self.screenHeight - Self.paddleHeight) {
      playerPaddleY = Float(Self.screenHeight - Self.paddleHeight)
    }

    // ---- AI paddle (low-X side): chase the ball with capped speed.
    let aiCentre = aiPaddleY + Float(Self.paddleHeight) / 2
    let targetY = ballY + Float(Self.ballSize) / 2
    let diff = targetY - aiCentre
    if diff > Self.paddleSpeed {
      aiPaddleY += Self.paddleSpeed
    } else if diff < -Self.paddleSpeed {
      aiPaddleY -= Self.paddleSpeed
    } else {
      aiPaddleY += diff
    }
    if aiPaddleY < 0 { aiPaddleY = 0 }
    if aiPaddleY > Float(Self.screenHeight - Self.paddleHeight) {
      aiPaddleY = Float(Self.screenHeight - Self.paddleHeight)
    }

    // ---- Ball: integrate, bounce.
    ballX += ballVX
    ballY += ballVY

    // Top/bottom walls.
    if ballY < 0 {
      ballY = 0
      ballVY = -ballVY
    }
    if ballY + Float(Self.ballSize) > Float(Self.screenHeight) {
      ballY = Float(Self.screenHeight - Self.ballSize)
      ballVY = -ballVY
    }

    // AI paddle (low-X side) collision: ball moving left (negative VX).
    if ballVX < 0
       && ballX < Float(Self.aiPaddleX + Self.paddleWidth)
       && ballX + Float(Self.ballSize) > Float(Self.aiPaddleX)
       && ballY + Float(Self.ballSize) > aiPaddleY
       && ballY < aiPaddleY + Float(Self.paddleHeight) {
      ballX = Float(Self.aiPaddleX + Self.paddleWidth)
      ballVX = -ballVX
      let hitOffset = (ballY + Float(Self.ballSize) / 2)
                    - (aiPaddleY + Float(Self.paddleHeight) / 2)
      ballVY += hitOffset * 0.05
    }

    // Player paddle (high-X side) collision: ball moving right (positive VX).
    if ballVX > 0
       && ballX + Float(Self.ballSize) > Float(Self.playerPaddleX)
       && ballX < Float(Self.playerPaddleX + Self.paddleWidth)
       && ballY + Float(Self.ballSize) > playerPaddleY
       && ballY < playerPaddleY + Float(Self.paddleHeight) {
      ballX = Float(Self.playerPaddleX - Self.ballSize)
      ballVX = -ballVX
      let hitOffset = (ballY + Float(Self.ballSize) / 2)
                    - (playerPaddleY + Float(Self.paddleHeight) / 2)
      ballVY += hitOffset * 0.05
    }

    // Off-screen: reset.
    if ballX + Float(Self.ballSize) < 0 {
      resetBall(toAI: false)   // ball left through AI side, serve toward player
    }
    if ballX > Float(Self.screenWidth) {
      resetBall(toAI: true)    // ball left through player side, serve toward AI
    }
  }

  mutating func render(to display: inout SSD1315) {
    display.fill(0x00)

    // Centre dashed line.
    var y = 0
    while y < Self.screenHeight {
      display.drawRect(x: Self.screenWidth / 2, y: y, width: 1, height: 2)
      y += 6
    }

    // Paddles.
    display.drawRect(
      x: Self.aiPaddleX,
      y: Int(aiPaddleY),
      width: Self.paddleWidth,
      height: Self.paddleHeight
    )
    display.drawRect(
      x: Self.playerPaddleX,
      y: Int(playerPaddleY),
      width: Self.paddleWidth,
      height: Self.paddleHeight
    )

    // Ball.
    display.drawRect(
      x: Int(ballX),
      y: Int(ballY),
      width: Self.ballSize,
      height: Self.ballSize
    )

    display.present()
  }
}
