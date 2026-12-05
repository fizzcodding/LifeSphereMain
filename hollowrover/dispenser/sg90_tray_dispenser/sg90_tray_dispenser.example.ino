#include <Arduino.h>
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>

const char *WIFI_SSID = "YOUR_WIFI_SSID";
const char *WIFI_PASS = "YOUR_WIFI_PASSWORD";
const char *FIREBASE_HOST = "https://YOUR-PROJECT-ID-default-rtdb.firebaseio.com";
const char *FIREBASE_MED_PATH = "/lifesphere/commands/medication.json";

constexpr uint8_t SERVO_PIN = 13;
constexpr uint8_t ACK_LED = 2;

constexpr int REST_ANGLE = 15;
constexpr int PUSH_ANGLE = 160;
constexpr uint16_t STEP_DELAY_MS = 18;
constexpr uint16_t HOLD_OPEN_MS = 1800;
constexpr bool AUTO_RETRACT = false;
constexpr uint32_t FIREBASE_POLL_MS = 400;

int currentAngle = REST_ANGLE;
uint32_t lastPollMs = 0;

void sendServoPulse(int angleDeg) {
  angleDeg = constrain(angleDeg, 0, 180);
  int pulseUs = 500 + (angleDeg * 2000) / 180;
  digitalWrite(SERVO_PIN, HIGH);
  delayMicroseconds(pulseUs);
  digitalWrite(SERVO_PIN, LOW);
  delayMicroseconds(20000 - pulseUs);
}

void moveServoTo(int targetDeg, int framesPerStep) {
  targetDeg = constrain(targetDeg, 0, 180);
  int dir = (targetDeg >= currentAngle) ? 1 : -1;
  while (currentAngle != targetDeg) {
    currentAngle += dir;
    for (int f = 0; f < framesPerStep; f++) {
      sendServoPulse(currentAngle);
    }
    if (STEP_DELAY_MS > 20) delay(STEP_DELAY_MS - 20);
  }
  for (int h = 0; h < 8; h++) {
    sendServoPulse(currentAngle);
  }
}

void ackMedicationFirebase() {
  if (WiFi.status() != WL_CONNECTED) return;
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  String url = String(FIREBASE_HOST) + String(FIREBASE_MED_PATH);
  if (!http.begin(client, url)) return;
  http.addHeader("Content-Type", "application/json");
  String payload = "{\"activate\":false,\"slot\":1,\"source\":\"DISPENSER_SG90\",\"ack\":true,\"ts\":" + String(millis()) + "}";
  http.PUT(payload);
  http.end();
}

void runTrayDispense() {
  digitalWrite(ACK_LED, HIGH);
  Serial.printf("DISPENSE_START %d -> %d deg\n", REST_ANGLE, PUSH_ANGLE);
  moveServoTo(PUSH_ANGLE, 1);
  if (AUTO_RETRACT) {
    delay(HOLD_OPEN_MS);
    moveServoTo(REST_ANGLE, 1);
  }
  digitalWrite(ACK_LED, LOW);
  Serial.println("DISPENSE_COMPLETE");
}

void pollFirebaseMedication() {
  if (WiFi.status() != WL_CONNECTED) return;
  uint32_t now = millis();
  if (now - lastPollMs < FIREBASE_POLL_MS) return;
  lastPollMs = now;

  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient http;
  String url = String(FIREBASE_HOST) + String(FIREBASE_MED_PATH);
  if (!http.begin(client, url)) return;
  http.setTimeout(1500);
  int code = http.GET();
  if (code == 200) {
    String body = http.getString();
    if (body.indexOf("\"activate\":true") >= 0) {
      http.end();
      ackMedicationFirebase();
      runTrayDispense();
      return;
    }
  }
  http.end();
}

void handleSerial() {
  static String line;
  while (Serial.available()) {
    char c = (char)Serial.read();
    if (c == '\r') continue;
    if (c == '\n') {
      line.trim();
      line.toUpperCase();
      if (line == "PUSH") {
        runTrayDispense();
      } else if (line == "REST") {
        moveServoTo(REST_ANGLE, 1);
        Serial.println("AT_REST");
      } else if (line.length() > 0) {
        Serial.println("Commands: PUSH, REST");
      }
      line = "";
    } else if (line.length() < 24) {
      line += c;
    }
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(SERVO_PIN, OUTPUT);
  pinMode(ACK_LED, OUTPUT);
  digitalWrite(SERVO_PIN, LOW);
  digitalWrite(ACK_LED, LOW);

  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  uint32_t t0 = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - t0 < 6000) {
    delay(150);
  }
  Serial.printf("SG90_DISPENSER_READY | WiFi=%s\n", WiFi.status() == WL_CONNECTED ? WiFi.localIP().toString().c_str() : "OFFLINE");
  Serial.println("Commands: PUSH, REST");
}

void loop() {
  handleSerial();
  pollFirebaseMedication();
  delay(10);
}
