
#include <Arduino.h>

// ============================================================
// HOLLOWROVER MOTOR TEST FIRMWARE
// Board: ESP32-S3
// Serial Monitor: 115200 baud
//
// Commands:
//   L+  Left motor forward
//   L-  Left motor reverse
//   R+  Right motor forward
//   R-  Right motor reverse
//   B   Both motors forward
//   X   Stop motors
//   T   Run automatic test sequence
//   I   Print pin / test status
//
// No BLE, PCA9685, or MPU6050 required.
// ============================================================

// Left motor driver
constexpr int PIN_RPWM_L = 4;
constexpr int PIN_LPWM_L = 5;

// Right motor driver
constexpr int PIN_RPWM_R = 6;
constexpr int PIN_LPWM_R = 7;

// Driver enable pins
constexpr int PIN_EN_L_R = 15;
constexpr int PIN_EN_L_L = 16;
constexpr int PIN_EN_R_R = 17;
constexpr int PIN_EN_R_L = 14;

// Change to -1 if that side runs in the wrong direction.
constexpr int MOTOR_DIR_L = 1;
constexpr int MOTOR_DIR_R = 1;

constexpr int PWM_MAX = 255;
constexpr float TEST_SPEED = 0.25f;
constexpr float MOTOR_DEADBAND = 0.05f;

float leftSpeed = 0.0f;
float rightSpeed = 0.0f;

bool autoTestActive = false;
uint8_t testPhase = 0;
uint32_t phaseStartMs = 0;

void setDriverEnable(bool enabled) {
  int level = enabled ? HIGH : LOW;

  digitalWrite(PIN_EN_L_R, level);
  digitalWrite(PIN_EN_L_L, level);
  digitalWrite(PIN_EN_R_R, level);
  digitalWrite(PIN_EN_R_L, level);
}

void setMotorRaw(int pinForward, int pinReverse, float speed) {
  speed = constrain(speed, -1.0f, 1.0f);

  if (fabsf(speed) < MOTOR_DEADBAND) {
    analogWrite(pinForward, 0);
    analogWrite(pinReverse, 0);
    return;
  }

  int duty = (int)(fabsf(speed) * PWM_MAX);
  duty = constrain(duty, 0, PWM_MAX);

  if (speed > 0.0f) {
    analogWrite(pinReverse, 0);
    analogWrite(pinForward, duty);
  } else {
    analogWrite(pinForward, 0);
    analogWrite(pinReverse, duty);
  }
}

void driveLeft(float speed) {
  leftSpeed = speed * MOTOR_DIR_L;
  setMotorRaw(PIN_RPWM_L, PIN_LPWM_L, leftSpeed);
}

void driveRight(float speed) {
  rightSpeed = speed * MOTOR_DIR_R;
  setMotorRaw(PIN_RPWM_R, PIN_LPWM_R, rightSpeed);
}

void stopAll() {
  leftSpeed = 0.0f;
  rightSpeed = 0.0f;

  setMotorRaw(PIN_RPWM_L, PIN_LPWM_L, 0.0f);
  setMotorRaw(PIN_RPWM_R, PIN_LPWM_R, 0.0f);

  Serial.println("STOP: PWM outputs set to zero.");
}

void printStatus() {
  Serial.printf(
      "LEFT requested=%+.2f | RIGHT requested=%+.2f | "
      "EN pins 15,16,17,14=%s | AUTO TEST=%s\n",
      leftSpeed, rightSpeed,
      autoTestActive ? "HIGH" : "HIGH",
      autoTestActive ? "RUNNING" : "IDLE");
}

void startAutomaticTest() {
  stopAll();

  autoTestActive = true;
  testPhase = 0;
  phaseStartMs = millis();

  setDriverEnable(true);

  Serial.println("AUTOMATIC TEST STARTED");
  Serial.println("Phase 1: LEFT forward");
}

void automaticTestStep() {
  if (!autoTestActive) return;

  if (millis() - phaseStartMs >= 1000) {
    testPhase++;
    phaseStartMs = millis();

    stopAll();

    if (testPhase >= 5) {
      autoTestActive = false;
      setDriverEnable(false);
      Serial.println("AUTOMATIC TEST COMPLETE");
      return;
    }

    Serial.printf("Starting phase %u\n", testPhase + 1);
  }

  switch (testPhase) {
    case 0:
      driveLeft(TEST_SPEED);
      break;

    case 1:
      driveLeft(-TEST_SPEED);
      break;

    case 2:
      driveRight(TEST_SPEED);
      break;

    case 3:
      driveRight(-TEST_SPEED);
      break;

    case 4:
      driveLeft(TEST_SPEED);
      driveRight(TEST_SPEED);
      break;
  }
}

void handleCommand(String command) {
  command.trim();
  command.toUpperCase();

  if (command == "X") {
    autoTestActive = false;
    stopAll();
    setDriverEnable(false);
    return;
  }

  if (command == "T") {
    startAutomaticTest();
    return;
  }

  if (command == "I") {
    printStatus();
    return;
  }

  if (autoTestActive) {
    Serial.println("Automatic test active. Send X to stop.");
    return;
  }

  setDriverEnable(true);

  if (command == "L+") {
    driveLeft(TEST_SPEED);
    driveRight(0.0f);
    Serial.println("LEFT FORWARD");
  } else if (command == "L-") {
    driveLeft(-TEST_SPEED);
    driveRight(0.0f);
    Serial.println("LEFT REVERSE");
  } else if (command == "R+") {
    driveLeft(0.0f);
    driveRight(TEST_SPEED);
    Serial.println("RIGHT FORWARD");
  } else if (command == "R-") {
    driveLeft(0.0f);
    driveRight(-TEST_SPEED);
    Serial.println("RIGHT REVERSE");
  } else if (command == "B") {
    driveLeft(TEST_SPEED);
    driveRight(TEST_SPEED);
    Serial.println("BOTH FORWARD");
  } else {
    Serial.println("Commands: L+, L-, R+, R-, B, X, T, I");
  }
}

void setup() {
  Serial.begin(115200);
  delay(500);

  pinMode(PIN_RPWM_L, OUTPUT);
  pinMode(PIN_LPWM_L, OUTPUT);
  pinMode(PIN_RPWM_R, OUTPUT);
  pinMode(PIN_LPWM_R, OUTPUT);

  pinMode(PIN_EN_L_R, OUTPUT);
  pinMode(PIN_EN_L_L, OUTPUT);
  pinMode(PIN_EN_R_R, OUTPUT);
  pinMode(PIN_EN_R_L, OUTPUT);

  setDriverEnable(false);
  stopAll();

  Serial.println();
  Serial.println("=== HOLLOWROVER MOTOR TESTER ===");
  Serial.println("ESP32-S3 | 115200 baud");
  Serial.println("Commands: L+, L-, R+, R-, B, X, T, I");
  Serial.println("Wheels must be lifted before testing.");
}

void loop() {
  static String input;

  while (Serial.available()) {
    char c = (char)Serial.read();

    if (c == '\r') continue;

    if (c == '\n') {
      handleCommand(input);
      input = "";
    } else if (input.length() < 16) {
      input += c;
    }
  }

  automaticTestStep();
}
