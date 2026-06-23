@_cdecl("app_main")
func main() {
  print("pong-swift-demo: starting up")

  let bus = I2CBus(port: 0, sda: 22, scl: 23)
  var display = SSD1315(bus: bus)
  let sensor = LSM6DS3(bus: bus)
  _ = Button(gpioPin: 9)   // initialise so the pin is configured; unused by Pong gameplay.

  print("pong-swift-demo: hardware ready")

  // Light smoothing on tilt — kill noise jitter, keep response snappy.
  // We use the X axis: ~0 at rest, so paddle sits at vertical centre on boot.
  let smoothing: Float = 0.3
  var smoothedX: Float = 0

  var game = PongGame()

  while true {
    let tilt = sensor.read()
    smoothedX = smoothedX * smoothing + tilt.x * (1 - smoothing)

    game.update(tiltX: smoothedX)
    game.render(to: &display)

    // ~30 FPS.
    vTaskDelay(33 / (1000 / UInt32(configTICK_RATE_HZ)))
  }
}
