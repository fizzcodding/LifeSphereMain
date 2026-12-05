#include <Arduino.h>
#include <Wire.h>
#include <math.h>
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <Adafruit_PWMServoDriver.h>
#include <BLEDevice.h>
#include <BLEScan.h>
#include <BLEAdvertisedDevice.h>

const char *WIFI_SSID = "YOUR_WIFI_SSID";
const char *WIFI_PASS = "YOUR_WIFI_PASSWORD";
const char *FIREBASE_HOST = "https://hollow-core-default-rtdb.firebaseio.com";
const char *FIREBASE_ROVER_PATH = "/lifesphere/commands/hollowrover.json";

constexpr uint32_t FIREBASE_POLL_MS = 450;
constexpr float ENTRANCE_DEFAULT_DIST_M = 2.15f;
constexpr float ENTRANCE_DEFAULT_SPEED = 0.35f;
constexpr float ENTRANCE_MS_PER_METER = 1490.0f;

constexpr int PIN_RPWM_L = 4;
constexpr int PIN_LPWM_L = 5;
constexpr int PIN_RPWM_R = 6;
constexpr int PIN_LPWM_R = 7;

constexpr int PIN_EN_L_R = 15;
constexpr int PIN_EN_L_L = 16;
constexpr int PIN_EN_R_R = 17;
constexpr int PIN_EN_R_L = 14;

constexpr int MOTOR_DIR_L = 1;
constexpr int MOTOR_DIR_R = 1;

constexpr int PIN_SDA = 8;
constexpr int PIN_SCL = 9;

constexpr uint8_t PCA_ADDR = 0x40;
constexpr uint8_t MPU_ADDR_1 = 0x68;
constexpr uint8_t MPU_ADDR_2 = 0x69;

constexpr uint8_t SERVO_LEFT_CH = 0;
constexpr uint8_t SERVO_RIGHT_CH = 1;

constexpr float SERVO_CENTER_DEG = 90.0f;
constexpr float SERVO_MAX_OFFSET_DEG = 30.0f;

constexpr bool SERVO_LEFT_REVERSED = false;
constexpr bool SERVO_RIGHT_REVERSED = true;

constexpr int SERVO_MIN_US = 500;
constexpr int SERVO_MAX_US = 2500;

constexpr int PIN_TRIG = 18;
constexpr int PIN_ECHO = 12;

constexpr float STOP_CM = 28.0f;
constexpr float CLEAR_CM = 36.0f;

const char *BEACON_UUID = "7a1f0001-5c3e-4b8a-9d2e-1f6b8c0a4e11";
const char *BEACON_NAME = "HollowRover-Beacon";

constexpr uint32_t BEACON_LOST_MS = 2500;

constexpr float HOMING_SPEED = 0.22f;
constexpr float TURN_SPEED = 0.18f;
constexpr float SEARCH_SPEED = 0.16f;

constexpr float TARGET_RSSI = -48.0f;
constexpr float TURN_TOLERANCE_DEG = 12.0f;
constexpr float SWEEP_COMPLETE_DEG = 360.0f;

constexpr float SPIN_YAW_SIGN = 1.0f;

constexpr float WHEELBASE_M = 0.26f;
constexpr float TRACK_M = 0.20f;

constexpr uint32_t CONTROL_PERIOD_MS = 20;
constexpr uint32_t TELEMETRY_PERIOD_MS = 250;
constexpr uint32_t OBSTACLE_CLEAR_MS = 800;

constexpr int PWM_MAX = 255;
constexpr float MOTOR_DEADBAND = 0.10f;

Adafruit_PWMServoDriver pca(PCA_ADDR, Wire);
BLEScan *bleScan = nullptr;

enum DriveMode {
  MODE_ACKERMANN,
  MODE_DIFFERENTIAL
};

enum NavState {
  NAV_SEARCHING,
  NAV_SWEEPING,
  NAV_TURNING,
  NAV_APPROACHING,
  NAV_BLOCKED,
  NAV_ENTRANCE
};

DriveMode driveMode = MODE_DIFFERENTIAL;
NavState navState = NAV_SEARCHING;

bool pcaOk = false;
bool imuOk = false;
bool obstacleBlocked = false;

volatile int latestRssi = -100;
volatile uint32_t lastBeaconMs = 0;
volatile bool beaconSeenFlag = false;

float yawDeg = 0.0f;
float gyroZBias = 0.0f;

float bestRssi = -127.0f;
float bestYaw = 0.0f;
float sweepStartYaw = 0.0f;

float currentLeft = 0.0f;
float currentRight = 0.0f;

uint32_t lastControlMs = 0;
uint32_t lastTelemetryMs = 0;
uint32_t lastImuMs = 0;
uint32_t lastFirebasePollMs = 0;
uint32_t obstacleClearSince = 0;
uint32_t lastSweepLegMs = 0;

int sweepDirection = 1;
float lastApproachRssi = -100.0f;

bool motorTestActive = false;
uint8_t motorTestPhase = 0;
uint32_t motorTestPhaseMs = 0;

bool entranceActive = false;
uint32_t entranceStartMs = 0;
uint32_t entranceDurationMs = 2200;
float entranceSpeed = ENTRANCE_DEFAULT_SPEED;
float entranceTargetYaw = 0.0f;
float entranceDistM = ENTRANCE_DEFAULT_DIST_M;

uint8_t mpuAddress = MPU_ADDR_1;

float clampFloat(float value, float low, float high) {
  if (value < low) return low;
  if (value > high) return high;
  return value;
}

float wrap180(float angle) {
  while (angle > 180.0f) angle -= 360.0f;
  while (angle < -180.0f) angle += 360.0f;
  return angle;
}

bool beaconFresh() {
  return beaconSeenFlag && (uint32_t)(millis() - lastBeaconMs) <= BEACON_LOST_MS;
}

const char *modeName() {
  return driveMode == MODE_ACKERMANN ? "AD" : "DD";
}

const char *stateName() {
  switch (navState) {
    case NAV_SEARCHING:   return "SEARCH";
    case NAV_SWEEPING:    return "SWEEP";
    case NAV_TURNING:     return "TURN";
    case NAV_APPROACHING: return "APPROACH";
    case NAV_BLOCKED:     return "BLOCKED";
    case NAV_ENTRANCE:    return "ENTRANCE";
  }
  return "UNKNOWN";
}

void setDriverEnable(bool enabled) {
  int level = enabled ? HIGH : LOW;
  digitalWrite(PIN_EN_L_R, level);
  digitalWrite(PIN_EN_L_L, level);
  digitalWrite(PIN_EN_R_R, level);
  digitalWrite(PIN_EN_R_L, level);
}

void setMotorRaw(int pinForward, int pinReverse, float speed) {
  speed = clampFloat(speed, -1.0f, 1.0f);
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

void driveSide(int side, float speed) {
  if (side == 0) {
    setMotorRaw(PIN_RPWM_L, PIN_LPWM_L, speed * MOTOR_DIR_L);
  } else {
    setMotorRaw(PIN_RPWM_R, PIN_LPWM_R, speed * MOTOR_DIR_R);
  }
}

void stopMotors() {
  currentLeft = 0.0f;
  currentRight = 0.0f;
  driveSide(0, 0.0f);
  driveSide(1, 0.0f);
}

float slew(float current, float target) {
  constexpr float MAX_STEP = 0.035f;
  if (target > current + MAX_STEP) return current + MAX_STEP;
  if (target < current - MAX_STEP) return current - MAX_STEP;
  return target;
}

uint16_t microsecondsToTicks(int us) {
  return (uint16_t)((uint32_t)us * 4096UL / 20000UL);
}

void writeServoDegrees(uint8_t channel, float degrees, bool reversed) {
  degrees = clampFloat(degrees, 0.0f, 180.0f);
  if (reversed) degrees = 180.0f - degrees;
  int pulseUs = SERVO_MIN_US + (int)((SERVO_MAX_US - SERVO_MIN_US) * degrees / 180.0f);
  pca.setPWM(channel, 0, microsecondsToTicks(pulseUs));
}

void centerSteering() {
  if (!pcaOk) return;
  writeServoDegrees(SERVO_LEFT_CH, SERVO_CENTER_DEG, SERVO_LEFT_REVERSED);
  writeServoDegrees(SERVO_RIGHT_CH, SERVO_CENTER_DEG, SERVO_RIGHT_REVERSED);
}

void setAckermannSteering(float steer) {
  if (!pcaOk) return;
  steer = clampFloat(steer, -1.0f, 1.0f);
  float steeringAngle = steer * SERVO_MAX_OFFSET_DEG;
  float leftAngle = SERVO_CENTER_DEG + steeringAngle;
  float rightAngle = SERVO_CENTER_DEG + steeringAngle;
  if (fabsf(steeringAngle) > 0.5f) {
    float roadWheelRad = fabsf(steeringAngle) * DEG_TO_RAD;
    float radius = WHEELBASE_M / tanf(roadWheelRad);
    float innerRad = atanf(WHEELBASE_M / fmaxf(0.05f, radius - TRACK_M / 2.0f));
    float outerRad = atanf(WHEELBASE_M / (radius + TRACK_M / 2.0f));
    float innerDeg = innerRad * RAD_TO_DEG;
    float outerDeg = outerRad * RAD_TO_DEG;
    if (steeringAngle > 0.0f) {
      leftAngle = SERVO_CENTER_DEG + innerDeg;
      rightAngle = SERVO_CENTER_DEG + outerDeg;
    } else {
      leftAngle = SERVO_CENTER_DEG - outerDeg;
      rightAngle = SERVO_CENTER_DEG - innerDeg;
    }
  }
  writeServoDegrees(SERVO_LEFT_CH, leftAngle, SERVO_LEFT_REVERSED);
  writeServoDegrees(SERVO_RIGHT_CH, rightAngle, SERVO_RIGHT_REVERSED);
}

bool initPCA() {
  if (!pca.begin()) return false;
  pca.setPWMFreq(50);
  delay(20);
  return true;
}

bool mpuWrite(uint8_t reg, uint8_t value) {
  Wire.beginTransmission(mpuAddress);
  Wire.write(reg);
  Wire.write(value);
  return Wire.endTransmission() == 0;
}

bool mpuReadBytes(uint8_t reg, uint8_t *buffer, uint8_t count) {
  Wire.beginTransmission(mpuAddress);
  Wire.write(reg);
  if (Wire.endTransmission(false) != 0) return false;
  uint8_t received = Wire.requestFrom(mpuAddress, count);
  if (received != count) return false;
  for (uint8_t i = 0; i < count; i++) {
    buffer[i] = Wire.read();
  }
  return true;
}

bool initMPUAt(uint8_t address) {
  mpuAddress = address;
  Wire.beginTransmission(mpuAddress);
  if (Wire.endTransmission() != 0) return false;
  if (!mpuWrite(0x6B, 0x00)) return false;
  if (!mpuWrite(0x1B, 0x00)) return false;
  if (!mpuWrite(0x1C, 0x00)) return false;
  delay(100);
  uint8_t id = 0;
  if (!mpuReadBytes(0x75, &id, 1)) return false;
  return true;
}

bool readGyroZ(float &gyroZ) {
  uint8_t data[2];
  if (!mpuReadBytes(0x47, data, 2)) return false;
  int16_t raw = (int16_t)(((uint16_t)data[0] << 8) | data[1]);
  gyroZ = (float)raw / 131.0f;
  return true;
}

void calibrateGyro() {
  Serial.println("Calibrating gyro; keep rover still.");
  float total = 0.0f;
  int valid = 0;
  for (int i = 0; i < 400; i++) {
    float z;
    if (readGyroZ(z)) {
      total += z;
      valid++;
    }
    delay(5);
  }
  if (valid > 0) gyroZBias = total / valid;
  yawDeg = 0.0f;
  lastImuMs = millis();
  Serial.printf("GYRO BIAS %.3f deg/s\n", gyroZBias);
}

void updateIMU() {
  if (!imuOk) return;
  uint32_t now = millis();
  uint32_t elapsed = now - lastImuMs;
  if (elapsed < 5) return;
  lastImuMs = now;
  float gyroZ;
  if (!readGyroZ(gyroZ)) return;
  yawDeg += (gyroZ - gyroZBias) * (elapsed / 1000.0f);
}

float readSonarCm() {
  digitalWrite(PIN_TRIG, LOW);
  delayMicroseconds(3);
  digitalWrite(PIN_TRIG, HIGH);
  delayMicroseconds(10);
  digitalWrite(PIN_TRIG, LOW);
  unsigned long duration = pulseIn(PIN_ECHO, HIGH, 25000UL);
  if (duration == 0) return 999.0f;
  float cm = duration / 58.0f;
  if (cm < 2.0f) return 999.0f;
  return cm;
}

void updateObstacle() {
  static uint32_t lastSonarMs = 0;
  static int nearCount = 0;
  uint32_t now = millis();
  if (now - lastSonarMs < 80) return;
  lastSonarMs = now;
  float cm = readSonarCm();
  if (cm < STOP_CM) {
    nearCount++;
    if (nearCount >= 2) {
      obstacleBlocked = true;
      obstacleClearSince = 0;
    }
  } else if (cm > CLEAR_CM) {
    nearCount = 0;
    if (obstacleBlocked) {
      if (obstacleClearSince == 0) obstacleClearSince = now;
      if (now - obstacleClearSince >= OBSTACLE_CLEAR_MS) {
        obstacleBlocked = false;
        obstacleClearSince = 0;
      }
    }
  } else {
    nearCount = 0;
    if (obstacleBlocked) obstacleClearSince = 0;
  }
}

void onScanComplete(BLEScanResults results);

class BeaconCallbacks : public BLEAdvertisedDeviceCallbacks {
  void onResult(BLEAdvertisedDevice device) override {
    bool uuidMatch = false;
    bool nameMatch = false;
    if (device.haveServiceUUID()) {
      uuidMatch = device.isAdvertisingService(BLEUUID(BEACON_UUID));
    }
    if (device.haveName()) {
      String receivedName = device.getName();
      String expectedName = BEACON_NAME;
      receivedName.trim();
      nameMatch = receivedName.equalsIgnoreCase(expectedName);
    }
    if (!uuidMatch && !nameMatch) {
      String payload = String(device.toString().c_str());
      payload.toLowerCase();
      String expectedUuid = String(BEACON_UUID);
      String expectedName = String(BEACON_NAME);
      expectedUuid.toLowerCase();
      expectedName.toLowerCase();
      uuidMatch = payload.indexOf(expectedUuid) >= 0;
      nameMatch = payload.indexOf(expectedName) >= 0;
    }
    if (!uuidMatch && !nameMatch) return;
    latestRssi = device.getRSSI();
    lastBeaconMs = millis();
    beaconSeenFlag = true;
  }
};

BeaconCallbacks beaconCallbacks;

void onScanComplete(BLEScanResults results) {
  (void)results;
  if (bleScan != nullptr) {
    bleScan->clearResults();
    bleScan->start(1, onScanComplete, false);
  }
}

void initBLE() {
  BLEDevice::init("HollowRover");
  bleScan = BLEDevice::getScan();
  if (bleScan == nullptr) {
    Serial.println("BLE scan init FAILED.");
    return;
  }
  bleScan->setAdvertisedDeviceCallbacks(&beaconCallbacks, true);
  bleScan->setActiveScan(true);
  bleScan->setInterval(100);
  bleScan->setWindow(80);
  bool started = bleScan->start(1, onScanComplete, false);
  Serial.printf("BLE scan start: %s\n", started ? "OK" : "FAILED");
}

void setDifferential(float left, float right) {
  currentLeft = slew(currentLeft, left);
  currentRight = slew(currentRight, right);
  driveSide(0, currentLeft);
  driveSide(1, currentRight);
}

void executeDifferentialTurn(float direction, float speed) {
  float turn = clampFloat(direction, -1.0f, 1.0f) * speed;
  setDifferential(-turn, turn);
}

void executeAckermannDrive(float speed, float steer) {
  if (!pcaOk) {
    setDifferential(speed, speed);
    return;
  }
  setAckermannSteering(steer);
  currentLeft = slew(currentLeft, speed);
  currentRight = slew(currentRight, speed);
  driveSide(0, currentLeft);
  driveSide(1, currentRight);
}

float parseJsonFloat(const String &body, const char *key, float fallback) {
  String pattern = String("\"") + key + "\":";
  int idx = body.indexOf(pattern);
  if (idx < 0) return fallback;
  int start = idx + pattern.length();
  while (start < (int)body.length() && body[start] == ' ') start++;
  int end = start;
  while (end < (int)body.length() && (isDigit(body[end]) || body[end] == '.' || body[end] == '-')) end++;
  if (end <= start) return fallback;
  return body.substring(start, end).toFloat();
}

void ackRoverFirebase(bool done) {
  if (WiFi.status() != WL_CONNECTED) return;
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  String url = String(FIREBASE_HOST) + String(FIREBASE_ROVER_PATH);
  if (!http.begin(client, url)) return;
  http.addHeader("Content-Type", "application/json");
  String payload = "{\"activate\":false,\"distance_m\":" + String(entranceDistM, 2) +
                   ",\"speed\":" + String(entranceSpeed, 2) +
                   ",\"duration_ms\":" + String(entranceDurationMs) +
                   ",\"source\":\"HOLLOWROVER\",\"ack\":" + String(done ? "true" : "false") +
                   ",\"ts\":" + String(millis()) + "}";
  http.PUT(payload);
  http.end();
}

void startEntranceMove(float distM, float speed, uint32_t durationMs) {
  entranceDistM = clampFloat(distM, 0.2f, 5.0f);
  entranceSpeed = clampFloat(speed, 0.15f, 0.75f);
  if (durationMs >= 250 && durationMs <= 15000) {
    entranceDurationMs = durationMs;
  } else {
    entranceDurationMs = (uint32_t)(entranceDistM * ENTRANCE_MS_PER_METER);
  }
  entranceTargetYaw = yawDeg;
  entranceStartMs = millis();
  entranceActive = true;
  navState = NAV_ENTRANCE;
  setDriverEnable(true);
  if (pcaOk) centerSteering();
  Serial.printf("ENTRANCE_START dist=%.2fm speed=%.2f dur=%lums\n", entranceDistM, entranceSpeed, (unsigned long)entranceDurationMs);
}

void stepEntranceMove() {
  if (!entranceActive) return;
  if (obstacleBlocked) {
    stopMotors();
    entranceActive = false;
    navState = NAV_BLOCKED;
    Serial.println("ENTRANCE_ABORTED_OBSTACLE");
    ackRoverFirebase(true);
    return;
  }
  uint32_t elapsed = millis() - entranceStartMs;
  if (elapsed >= entranceDurationMs) {
    stopMotors();
    if (pcaOk) centerSteering();
    entranceActive = false;
    navState = NAV_SEARCHING;
    Serial.println("ENTRANCE_COMPLETE");
    ackRoverFirebase(true);
    return;
  }
  float error = imuOk ? wrap180(entranceTargetYaw - yawDeg) : 0.0f;
  if (driveMode == MODE_DIFFERENTIAL) {
    float corr = clampFloat(error / 90.0f, -0.25f, 0.25f);
    setDifferential(entranceSpeed - corr, entranceSpeed + corr);
  } else {
    float steer = clampFloat(error / 45.0f, -0.4f, 0.4f);
    executeAckermannDrive(entranceSpeed, steer);
  }
}

void pollFirebaseRover() {
  if (entranceActive || motorTestActive) return;
  if (WiFi.status() != WL_CONNECTED) return;
  uint32_t now = millis();
  if (now - lastFirebasePollMs < FIREBASE_POLL_MS) return;
  lastFirebasePollMs = now;

  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  String url = String(FIREBASE_HOST) + String(FIREBASE_ROVER_PATH);
  if (!http.begin(client, url)) return;
  http.setTimeout(1500);
  int code = http.GET();
  if (code == 200) {
    String body = http.getString();
    if (body.indexOf("\"activate\":true") >= 0) {
      float distM = parseJsonFloat(body, "distance_m", ENTRANCE_DEFAULT_DIST_M);
      float spd = parseJsonFloat(body, "speed", ENTRANCE_DEFAULT_SPEED);
      uint32_t dur = (uint32_t)parseJsonFloat(body, "duration_ms", 0.0f);
      http.end();
      ackRoverFirebase(false);
      startEntranceMove(distM, spd, dur);
      return;
    }
  }
  http.end();
}

void startMotorTest() {
  if (motorTestActive) {
    Serial.println("Motor test already running.");
    return;
  }
  motorTestActive = true;
  motorTestPhase = 0;
  motorTestPhaseMs = millis();
  stopMotors();
  setDriverEnable(true);
  Serial.println("MOTOR TEST START (50% PWM, 1.5 s per phase)");
}

void motorTestStep() {
  if (!motorTestActive) return;
  uint32_t now = millis();
  if (now - motorTestPhaseMs >= 1500) {
    motorTestPhase++;
    motorTestPhaseMs = now;
    stopMotors();
    if (motorTestPhase >= 4) {
      motorTestActive = false;
      setDriverEnable(false);
      Serial.println("MOTOR TEST COMPLETE");
      return;
    }
    Serial.printf("Motor test phase %u\n", motorTestPhase + 1);
  }
  switch (motorTestPhase) {
    case 0: currentLeft = 0.50f; driveSide(0, currentLeft); break;
    case 1: currentLeft = -0.50f; driveSide(0, currentLeft); break;
    case 2: currentRight = 0.50f; driveSide(1, currentRight); break;
    case 3: currentRight = -0.50f; driveSide(1, currentRight); break;
  }
}

void selectMode(DriveMode requested) {
  if (requested == MODE_ACKERMANN && !pcaOk) {
    driveMode = MODE_DIFFERENTIAL;
    Serial.println("PCA unavailable: DD selected.");
    return;
  }
  driveMode = requested;
  if (driveMode == MODE_ACKERMANN) centerSteering();
  Serial.printf("MODE %s\n", modeName());
}

void handleSerial() {
  static String line;
  while (Serial.available()) {
    char c = (char)Serial.read();
    if (c == '\r') continue;
    if (c == '\n') {
      line.trim();
      line.toUpperCase();
      if (line == "AD") {
        selectMode(MODE_ACKERMANN);
      } else if (line == "DD") {
        selectMode(MODE_DIFFERENTIAL);
      } else if (line == "MT") {
        startMotorTest();
      } else if (line == "GO") {
        startEntranceMove(ENTRANCE_DEFAULT_DIST_M, ENTRANCE_DEFAULT_SPEED, 0);
      } else if (line == "I") {
        Serial.printf("MODE=%s STATE=%s WIFI=%d PCA=%d MPU=%d BLE=%d RSSI=%d YAW=%.1f BLOCKED=%d L=%.2f R=%.2f\n",
                      modeName(), stateName(), WiFi.status() == WL_CONNECTED ? 1 : 0, pcaOk, imuOk,
                      beaconFresh(), (int)latestRssi, yawDeg, obstacleBlocked, currentLeft, currentRight);
      } else if (line.length() > 0) {
        Serial.println("Commands: AD, DD, MT, GO, I");
      }
      line = "";
    } else if (line.length() < 32) {
      line += c;
    }
  }
}

void beginSweep() {
  navState = NAV_SWEEPING;
  sweepStartYaw = yawDeg;
  bestYaw = yawDeg;
  bestRssi = -127.0f;
  sweepDirection = 1;
  lastSweepLegMs = millis();
  Serial.println("BEACON FOUND: starting autonomous hunt.");
}

void updateBestBeaconDirection() {
  int rssi = latestRssi;
  if (beaconFresh() && rssi > bestRssi) {
    bestRssi = (float)rssi;
    bestYaw = yawDeg;
  }
}

void stopForObstacle() {
  stopMotors();
  if (pcaOk) centerSteering();
  navState = NAV_BLOCKED;
}

void updateNavigation() {
  bool found = beaconFresh();
  if (obstacleBlocked) {
    stopForObstacle();
    return;
  }
  if (navState == NAV_BLOCKED) {
    navState = found ? NAV_SWEEPING : NAV_SEARCHING;
    if (found) {
      sweepStartYaw = yawDeg;
      bestRssi = -127.0f;
      bestYaw = yawDeg;
    }
    return;
  }
  if (!found) {
    navState = NAV_SEARCHING;
    stopMotors();
    return;
  }
  if (navState == NAV_SEARCHING) beginSweep();
  updateBestBeaconDirection();
  switch (navState) {
    case NAV_SEARCHING:
    case NAV_ENTRANCE:
      break;
    case NAV_SWEEPING: {
      float progress = fabsf(yawDeg - sweepStartYaw);
      if (progress >= SWEEP_COMPLETE_DEG) {
        navState = NAV_TURNING;
        Serial.printf("SWEEP DONE | BEST RSSI %.0f | YAW %.1f\n", bestRssi, bestYaw);
        break;
      }
      if (driveMode == MODE_DIFFERENTIAL) {
        executeDifferentialTurn((float)sweepDirection, TURN_SPEED);
      } else {
        if (millis() - lastSweepLegMs > 3000) {
          sweepDirection *= -1;
          lastSweepLegMs = millis();
        }
        executeAckermannDrive(SEARCH_SPEED, (float)sweepDirection * 0.65f);
      }
      break;
    }
    case NAV_TURNING: {
      float error = wrap180(bestYaw - yawDeg);
      if (fabsf(error) <= TURN_TOLERANCE_DEG) {
        navState = NAV_APPROACHING;
        lastApproachRssi = (float)latestRssi;
        break;
      }
      float direction = (error * SPIN_YAW_SIGN >= 0.0f) ? 1.0f : -1.0f;
      if (driveMode == MODE_DIFFERENTIAL) {
        executeDifferentialTurn(direction, TURN_SPEED);
      } else {
        float steer = clampFloat(error / 45.0f, -1.0f, 1.0f);
        executeAckermannDrive(SEARCH_SPEED, steer);
      }
      break;
    }
    case NAV_APPROACHING: {
      int rssi = latestRssi;
      if (rssi >= TARGET_RSSI) {
        stopMotors();
        if (pcaOk) centerSteering();
        break;
      }
      float error = wrap180(bestYaw - yawDeg);
      if (driveMode == MODE_DIFFERENTIAL) {
        float turn = clampFloat(error / 90.0f, -0.7f, 0.7f);
        float left = HOMING_SPEED - turn;
        float right = HOMING_SPEED + turn;
        float peak = fmaxf(fabsf(left), fabsf(right));
        if (peak > 1.0f) {
          left /= peak;
          right /= peak;
        }
        setDifferential(left, right);
      } else {
        float steer = clampFloat(error / 45.0f, -1.0f, 1.0f);
        executeAckermannDrive(HOMING_SPEED, steer);
      }
      if (rssi < lastApproachRssi - 8.0f) {
        navState = NAV_SWEEPING;
        sweepStartYaw = yawDeg;
        bestRssi = (float)rssi;
        bestYaw = yawDeg;
      }
      lastApproachRssi = (float)rssi;
      break;
    }
    case NAV_BLOCKED:
      stopMotors();
      break;
  }
}

void printTelemetry() {
  uint32_t now = millis();
  if (now - lastTelemetryMs < TELEMETRY_PERIOD_MS) return;
  lastTelemetryMs = now;
  bool visible = beaconFresh();
  float dist = readSonarCm();
  Serial.printf("WIFI %d | RSSI %s | DIST %s | BLK %d | %-8s | PCA %s MPU %s BLE %s | MODE %s | L %.2f R %.2f\n",
                WiFi.status() == WL_CONNECTED ? 1 : 0,
                visible ? String((int)latestRssi).c_str() : "no beacon",
                dist < 900.0f ? String(dist, 1).c_str() : "none",
                obstacleBlocked ? 1 : 0,
                stateName(),
                pcaOk ? "ok" : "fail",
                imuOk ? "ok" : "fail",
                visible ? "ok" : "searching",
                modeName(),
                currentLeft,
                currentRight);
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
  pinMode(PIN_TRIG, OUTPUT);
  pinMode(PIN_ECHO, INPUT);
  setDriverEnable(false);
  stopMotors();

  Wire.begin(PIN_SDA, PIN_SCL);
  Wire.setClock(400000);

  Serial.println();
  Serial.println("=== HollowRover Autonomous + Firebase Entrance Firmware ===");

  pcaOk = initPCA();
  Serial.printf("PCA9685: %s\n", pcaOk ? "OK" : "NOT FOUND");

  if (initMPUAt(MPU_ADDR_1)) {
    imuOk = true;
  } else if (initMPUAt(MPU_ADDR_2)) {
    imuOk = true;
  }
  Serial.printf("MPU6050: %s\n", imuOk ? "OK" : "NOT FOUND");
  if (imuOk) calibrateGyro();

  driveMode = pcaOk ? MODE_ACKERMANN : MODE_DIFFERENTIAL;
  if (pcaOk) centerSteering();
  Serial.printf("Initial mode: %s\n", modeName());

  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  uint32_t wt0 = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - wt0 < 6000) {
    delay(150);
  }
  Serial.printf("WiFi: %s\n", WiFi.status() == WL_CONNECTED ? WiFi.localIP().toString().c_str() : "OFFLINE");

  initBLE();
  setDriverEnable(true);

  lastControlMs = millis();
  lastTelemetryMs = millis();
  lastImuMs = millis();
  lastFirebasePollMs = millis();

  Serial.println("READY | Commands: AD, DD, MT, GO, I");
}

void loop() {
  handleSerial();
  updateIMU();
  updateObstacle();
  pollFirebaseRover();

  uint32_t now = millis();
  if (motorTestActive) {
    motorTestStep();
  } else if (entranceActive) {
    if (now - lastControlMs >= CONTROL_PERIOD_MS) {
      lastControlMs = now;
      stepEntranceMove();
    }
  } else if (now - lastControlMs >= CONTROL_PERIOD_MS) {
    lastControlMs = now;
    if (!imuOk) {
      stopMotors();
    } else {
      updateNavigation();
    }
  }

  printTelemetry();
}
