clc
clear
% Lectura sensor de ultrasonido HC-SR04 (Comprar para la proxima clase)
MCU=arduino('COM3','Uno','Libraries','Ultrasonic');
%MCU=serialport('COMX',9600); % Puerto donde está el ESP32
ultrasonic_Sensor=ultrasonic(MCU,'D2','D3','OutputFormat','double'); %(TRIGGER_pin,Echo_Pin)
while(true)
    Distance=round(readDistance(ultrasonic_Sensor)*100,0); %ROUND ES REDONDEAR LAS CIFRAS DECIMALES , readDistance es el que va a medir esta haciendo la caracterizacion
    fprintf('Distancia:%2.0d\n\n',Distance);
    pause(0.5);
end
