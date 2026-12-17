// Spatial Entanglements · Tense-gritter C
// ESP32-S2 + BNO055 motion sensor + flex sensors → OSC over WiFi → Max (UDP port 44444)
// Original sketch: 3S-4-240902_flex_Array.ino (2 September 2024)
// Florian Goeschke · CC BY-NC-SA 4.0

#include <WiFi.h>
#include <WiFiUdp.h>
#include <OSCMessage.h>
//#include <Adafruit_ADS1X15.h>
#include <Wire.h>
#include <Ewma.h>
#include <Adafruit_BNO055.h>
#include <utility/imumaths.h>
#include <Adafruit_Sensor.h>

/* Set the delay between fresh samples */
#define BNO055_SAMPLERATE_DELAY_MS (5)

Adafruit_BNO055 bno = Adafruit_BNO055(-1, 0x28);
// Check I2C device address and correct line below (by default address is 0x29 or 0x28)
//                                   id, address

// WiFi network name and password: in secrets.h (copy secrets.example.h, not in git)
#include "secrets.h"
const char * networkName = WIFI_SSID;
const char * networkPswd = WIFI_PASSWORD;

//IP address to send UDP data to:
// either use the ip address of the server or
// a network broadcast address
const IPAddress udpAddress(192, 168, 0, 101);
const int udpPort = 44444;

//Are we currently connected?
boolean connected = false;

//The udp library class

WiFiUDP udp;

int touchValue = 0;
int fsr1 = 0;
int fsr2 = 0;
int flexPin = 0;
int flexPinAvg = 0;


int flexValue1 = analogRead(9);    //Thing plus: 39    S-2:9  !!                                                                       
int flexValue2 = analogRead(7);    //Thing plus: 36    S-2:7  !!
int flexValue3 = analogRead(6);    //Thing plus: 32    S-2:6  !!
int flexValue4 = analogRead(10);   //Thing plus: 33    S-2:10 !!

    
int flexAvg4 = (int)(flexValue1 + flexValue2 + flexValue3 + flexValue4) / 4;


//flex sensors
/*
const int flexPin1 = analogRead(9);      // Pin connected to voltage divider output
const int flexPin2 = analogRead(7);
const int flexPin3 = analogRead(6);
const int flexPin4 = analogRead(10);
*/
int value; //save analog value

// Array: Define the number of samples to keep track of. The higher the number, the
// more the readings will be smoothed, but the slower the output will respond to
// the input. Using a constant rather than a normal variable lets us use this
// value to determine the size of the readings array.
const int numReadings = 10;

int readings[numReadings];      // the readings from the analog input
int readIndex = 0;              // the index of the current reading
int total = 0;                  // the running total
int average = 0;                // the average


OSCMessage msg_start("/esp/millis/start");
OSCMessage msg_touch("/esp/touch");
OSCMessage msg_orientation("/esp/orientation");
OSCMessage msg_accel("/esp/accel");
OSCMessage msg_gyro("/esp/gyro"); // test
OSCMessage msg_quat("/esp/quat");
OSCMessage msg_fsr("/esp/fsr");
OSCMessage msg_end("/esp/millis/end");

/*Adafruit_ADS1115 ads;*/
imu::Vector<3> euler;
imu::Vector<3> accel;
imu::Vector<3> gyro;
imu::Quaternion quat = bno.getQuat();



bool registered = false;

WiFiServer server(80);
bool bno_error = false;

float flexMin[4];
float flexMax[4];
float flexValue[4];
float flexNorm[4];

  //filters
  
Ewma adcFilter0(0.1);
Ewma adcFilter1(0.1);
Ewma adcFilter2(0.1);
Ewma adcFilter3(0.1);

/*  Ewma adcFilter4(0.1);
  Ewma adcFilter5(0.1);
  Ewma adcFilter6(0.1);
  Ewma adcFilter7(0.1);*/

void setup() {
  // Initialize hardware serial:
  Serial.begin(115200);
  //Wire.begin(4, 15); //Wire.begin(SDA, SCL);
  /* Initialise the BNO055 orientation sensor */
  if (!bno.begin())
  {
    /* There was a problem detecting the BNO055 ... check your connections */
    Serial.print("Ooops, no BNO055 detected ... Check your wiring or I2C ADDR!");
    bno_error = true;
    //while(1);
  }
  /* Display the current temperature */
  if (!bno_error) {
    int8_t temp = bno.getTemp();
    Serial.print("Current Temperature: ");
    Serial.print(temp);
    Serial.println(" C");
    Serial.println("");

    bno.setExtCrystalUse(true);

    Serial.println("Calibration status values: 0=uncalibrated, 3=fully calibrated");
  

/*pinMode(flexPin1, INPUT);
  pinMode(flexPin2, INPUT);
  pinMode(flexPin3, INPUT);
  pinMode(flexPin4, INPUT);
  
  int flexPinAvg = (int)(flexPin1 + flexPin2 + flexPin3 + flexPin4) / 4;
  Serial.println(flexPinAvg);
  delay(10);
  */

  }
  
//Arrray:
  
    {
    for (int i=0;i<4;i++) {
      flexMin[i]=200;
      flexMax[i]=10000;
    }


    //Initialize hardware serial:
    Serial.begin(115200);
    Serial.println("Hello!");
    Wire.begin();


  //Connect to the WiFi network
connectToWiFi(networkName, networkPswd);

  /*//ADS 1115*/
  /*Serial.println("Getting single-ended readings from AIN0..3");
    Serial.println("ADC Range: +/- 6.144V (1 bit = 3mV/ADS1015, 0.1875mV/ADS1115)");

    if (!ads.begin()) {
    Serial.println("Failed to initialize ADS.");
    while (1); {
       delay (10);
    }
    }
    Serial.println("ADS 1115 Found!");*/
    }
}


void loop() {


  {

    flexMin[0]=1000;
    flexMax[0]=9000;
    flexValue[0] = adcFilter0.filter(analogRead(9));
    if (flexValue[0]<flexMin[0]) flexMin[0]=flexValue[0];
    if (flexValue[0]>flexMax[0]) flexMax[0]=flexValue[0];
    flexNorm[0] = (flexValue[0]-flexMin[0])/(flexMax[0]-flexMin[0]);

    flexMin[1]=1000;
    flexMax[1]=9000;
    flexValue[1] = adcFilter1.filter(analogRead(7));
    if (flexValue[1]<flexMin[1]) flexMin[1]=flexValue[1];
    if (flexValue[1]>flexMax[1]) flexMax[1]=flexValue[1];
    flexNorm[1] = (flexValue[1]-flexMin[1])/(flexMax[1]-flexMin[1]);

    flexMin[2]=1000;
    flexMax[2]=9000;
    flexValue[2] = adcFilter2.filter(analogRead(6));
    if (flexValue[2]<flexMin[2]) flexMin[2]=flexValue[2];
    if (flexValue[2]>flexMax[2]) flexMax[2]=flexValue[2];
    flexNorm[2] = (flexValue[2]-flexMin[2])/(flexMax[2]-flexMin[2]);

    flexMin[3]=1000;
    flexMax[3]=9000;
    flexValue[3] = adcFilter3.filter(analogRead(10));
    if (flexValue[3]<flexMin[3]) flexMin[3]=flexValue[3];
    if (flexValue[3]>flexMax[3]) flexMax[3]=flexValue[3];
    flexNorm[3] = (flexValue[3]-flexMin[3])/(flexMax[3]-flexMin[3]);


    /*int flexAvg4 =(flexNorm[1] + flexNorm[2] + flexNorm[3] + flexNorm[4]) / 4;
    Serial.println(flexAvg4);*/
    

    OSCMessage msg1("/es4p/flexValue1");
    msg1.add((float) flexNorm[0]);

    udp.beginPacket(udpAddress, udpPort);
    msg1.send(udp);
    udp.endPacket();
    msg1.empty();
    

    OSCMessage msg2("/esp/flexValue2");
    msg2.add((float) flexNorm[01]);

    udp.beginPacket(udpAddress, udpPort);
    msg2.send(udp);
    udp.endPacket();
    msg2.empty();
    

    OSCMessage msg3("/esp/flexValue3");
    msg3.add((float) flexNorm[2]);

    udp.beginPacket(udpAddress, udpPort);
    msg3.send(udp);
    udp.endPacket();
    msg3.empty();


    OSCMessage msg4("/esp/flexValue4");
    msg4.add((float) flexNorm[3]);

    udp.beginPacket(udpAddress, udpPort);
    msg4.send(udp);
    udp.endPacket();
    msg4.empty();

    OSCMessage msg5("/esp/flexAvg4");
    msg4.add((float) flexNorm[3]);

    udp.beginPacket(udpAddress, udpPort);
    msg5.send(udp);
    udp.endPacket();
    msg5.empty();

    Serial.println("-----------------------------------------------------------");
    Serial.print("flex1: "); Serial.print(flexNorm[0]); Serial.println("  ");
    Serial.print("flex2: "); Serial.print(flexNorm[1]); Serial.println("  ");
    Serial.print("flex3: "); Serial.print(flexNorm[2]); Serial.println("  ");
    Serial.print("flex4: "); Serial.print(flexNorm[3]); Serial.println("  ");
//  Serial.println("flexAvg4: ");Serial.print(flexAvg4); Serial.println("  ");

delay(100);

    
    
/*value = analogRead(flexPin1);         //Read and save analog value from potentiometer
  Serial.println(value);                //Print value
  Serial.println("\t");
 
  value = analogRead(flexPin2);         //Read and save analog value from potentiometer
  Serial.println(value); 
  Serial.println("\t");
  Serial.println(); 
  
  value = analogRead(flexPin3);         //Read and save analog value from potentiometer
  Serial.println(value);                //Print value
  Serial.println("\t");
  Serial.println(); 
  
  value = analogRead(flexPin4);         //Read and save analog value from potentiometer
  Serial.println(value);
  Serial.println("\t");
  Serial.println(); */


    delay(25);
  }

{
/*    OSCMessage msg1("/esp/flexPin1");
    msg1.add((float) flexPin1);

    udp.beginPacket(udpAddress, udpPort);
    msg1.send(udp);
    udp.endPacket();
    msg1.empty();


    OSCMessage msg2("/esp/flexPin2");
    msg2.add((int) flexPin2);

    udp.beginPacket(udpAddress, udpPort);
    msg2.send(udp);
    udp.endPacket();
    msg2.empty();


    OSCMessage msg3("/esp/flexPin3");
    msg3.add((int) flexPin3);

    udp.beginPacket(udpAddress, udpPort);
    msg3.send(udp);
    udp.endPacket();
    msg3.empty();


    OSCMessage msg4("/esp/flexPin4");
    msg4.add((int) flexPin4);

    udp.beginPacket(udpAddress, udpPort);
    msg4.send(udp);
    udp.endPacket();
    msg4.empty();


    OSCMessage msg5("/esp/flexPin");
    msg5.add((int) flexPin);

    udp.beginPacket(udpAddress, udpPort);
    msg4.send(udp);
    udp.endPacket();
    msg4.empty();*/
    
    
    delay(25);
  }
    

  if (!bno_error) {
    euler = bno.getVector(Adafruit_BNO055::VECTOR_EULER);
    accel = bno.getVector(Adafruit_BNO055::VECTOR_ACCELEROMETER);
    gyro = bno.getVector(Adafruit_BNO055::VECTOR_GYROSCOPE);
    quat = bno.getQuat();


  }

  //Display the floating point data;
  Serial.println();
  Serial.print("X: ");
  Serial.print(euler.x());
  Serial.print(" Y: ");
  Serial.print(euler.y());
  Serial.print(" Z: ");
  Serial.print(euler.z());
  Serial.print("\t\t");
  Serial.println(" ");

  Serial.print(F("Quaternion: "));
  Serial.print((float)quat.w(), 4);
  Serial.print(F(", "));
  Serial.print((float)quat.x(), 4);
  Serial.print(F(", "));
  Serial.print((float)quat.y(), 4);
  Serial.print(F(", "));
  Serial.print((float)quat.z(), 4);
  Serial.println(F(""));
  //quat = bno.getQuat();

  Serial.print(F("Gyro: "));
  Serial.print((float)gyro.x(), 4);
  Serial.print(F(", "));
  Serial.print((float)gyro.y(), 4);
  Serial.print(F(", "));
  Serial.print((float)gyro.z(), 4);
  Serial.println(F(""));
  Serial.println();


  //OSC send

  /*msg_start.add((unsigned int) millis());
    udp.beginPacket(udpAddress, udpPort);
    msg_start.send(udp);
    udp.endPacket();
    msg_start.empty();*/

  /*
    msg_touch.add((float) touchValue);
    udp.beginPacket(udpAddress, udpPort);
    msg_touch.send(udp);
    udp.endPacket();
    msg_touch.empty();
  */
  /*
    msg_fsr.add((float) fsr1);
    msg_fsr.add((float) fsr2);
    udp.beginPacket(udpAddress, udpPort);
    msg_fsr.send(udp);
    udp.endPacket();
    msg_fsr.empty();*/


    msg_orientation.add((float) euler.x());
    msg_orientation.add((float) euler.y());
    msg_orientation.add((float) euler.z());
    udp.beginPacket(udpAddress, udpPort);
    msg_orientation.send(udp);
    udp.endPacket();
    msg_orientation.empty();

    msg_accel.add((float) accel.x());
    msg_accel.add((float) accel.y());
    msg_accel.add((float) accel.z());
    udp.beginPacket(udpAddress, udpPort);
    msg_accel.send(udp);
    udp.endPacket();
    msg_accel.empty();

    msg_gyro.add((float) gyro.x());
    msg_gyro.add((float) gyro.y());
    msg_gyro.add((float) gyro.z());
    udp.beginPacket(udpAddress, udpPort);
    msg_gyro.send(udp);
    udp.endPacket();
    msg_gyro.empty();

    msg_quat.add((float) quat.w());
    msg_quat.add((float) quat.x());
    msg_quat.add((float) quat.y());
    msg_quat.add((float) quat.z());
    udp.beginPacket(udpAddress, udpPort);
    msg_quat.send(udp);
    udp.endPacket();
    msg_quat.empty();

  }


  /* msg_end.add((unsigned int) millis());
    udp.beginPacket(udpAddress, udpPort);
    msg_end.send(udp);
    udp.endPacket();
    msg_end.empty();*/


  //Wait for 25ms



//Print Calibration

void displayCalStatus(void)
{
  /* Get the four calibration values (0..3) */
  /* Any sensor data reporting 0 should be ignored, */
  /* 3 means 'fully calibrated" */
  uint8_t system, gyro, accel, mag;
  system = gyro = accel = mag = 0;
  bno.getCalibration(&system, &gyro, &accel, &mag);

  /* The data should be ignored until the system calibration is > 0 */
  Serial.print("\t");
  if (!system)
  {
    Serial.print("! ");
  }

  /* Display the individual values */
  Serial.print("Sys:");
  Serial.print(system, DEC);
  Serial.print(" G:");
  Serial.print(gyro, DEC);
  Serial.print(" A:");
  Serial.print(accel, DEC);
  Serial.print(" M:");
  Serial.println(mag, DEC);
}



void connectToWiFi(const char * ssid, const char * pwd) {
  Serial.println("Connecting to WiFi network: " + String(ssid));

  // delete old config
  WiFi.disconnect(true);
  //register event handler

  if (!registered) {
    registered = true;
    WiFi.onEvent(WiFiEvent);
  }


  //Initiate connection
  WiFi.begin(ssid, pwd);
  Serial.println("Waiting for WIFI connection...");

  //initiate server
  server.begin();
}

//wifi event handler
void WiFiEvent(WiFiEvent_t event) {
  switch (event) {
    case SYSTEM_EVENT_STA_GOT_IP:
      //When connected set
      Serial.print("WiFi connected! IP address: ");
      Serial.println(WiFi.localIP());
      //initializes the UDP state
      //This initializes the transfer buffer
      udp.begin(WiFi.localIP(), udpPort);
      connected = true;
      break;
    case SYSTEM_EVENT_STA_DISCONNECTED:
      Serial.println("WiFi lost connection");
      connected = false;
      Serial.println("trying to reconnect");
      WiFi.disconnect(true);
      Serial.println("IP after disconnect");
      Serial.println(WiFi.localIP());
      //Initiate connection
      Serial.println("connect....");
      connectToWiFi(networkName, networkPswd);
      delay(1000);
      break;
  }
}

void wifiserver() {
  WiFiClient client = server.available();   // listen for incoming clients

  if (client) {                             // if you get a client,
    Serial.println("New Client.");           // print a message out the serial port
    String currentLine = "";                // make a String to hold incoming data from the client
    while (client.connected()) {            // loop while the client's connected
      if (client.available()) {             // if there's bytes to read from the client,
        char c = client.read();             // read a byte, then
        Serial.write(c);                    // print it out the serial monitor
        if (c == '\n') {                    // if the byte is a newline character

          // if the current line is blank, you got two newline characters in a row.
          // that's the end of the client HTTP request, so send a response:
          if (currentLine.length() == 0) {
            // HTTP headers always start with a response code (e.g. HTTP/1.1 200 OK)
            // and a content-type so the client knows what's coming, then a blank line:
            client.println("HTTP/1.1 200 OK");
            client.println("Content-type:text/html");
            client.println();

            //information first
            client.println("Interface C1<br>");

            client.println("<br>");
            if (bno_error) {
              client.println("Error in BNO055<br>");
            }

            client.println("<br>");

            // the content of the HTTP response follows the header:
            client.print("Click <a href=\"/H\">here</a> to turn the LED on pin 2 off.<br>");
            client.print("Click <a href=\"/L\">here</a> to turn the LED on pin 2 on.<br>");

            // The HTTP response ends with another blank line:
            client.println();
            // break out of the while loop:
            break;
          } else {    // if you got a newline, then clear currentLine:
            currentLine = "";
          }
        } else if (c != '\r') {  // if you got anything else but a carriage return character,
          currentLine += c;      // add it to the end of the currentLine
        }

        // Check to see if the client request was "GET /H" or "GET /L":
        if (currentLine.endsWith("GET /H")) {
          digitalWrite(2, HIGH);               // GET /H turns the LED on
        }
        if (currentLine.endsWith("GET /L")) {
          digitalWrite(2, LOW);                // GET /L turns the LED off
        }
      }
    }
    // close the connection:
    client.stop();
    Serial.println("Client Disconnected.");
  }
}
