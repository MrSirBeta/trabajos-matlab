clc
clear
MCU=arduino('COM3','Uno','libraries',{'Servo','Ultrasonic'});
Engine=servo(MCU,'D5');
Activate_Right=0; %Activar motor a la derecha
Activate_Left=0; %Activar motor a la izquierda
%%%%
% Caracterizacion de los sensores fotoelectricos (compre sensores de 12 mm
% de cabeza grande)
Value_Min=NaN; %valor por definir
Value_Max=NaN; %valor por definir
%
while(true)
    Measurement_Fotoresistor=round(readVoltage(MCU,'AO'),2);
    disp(['Intensidad:',num2str(Measurement_Fotoresistor)]);
    pause(1);
    if(Measurement_Fotoresistor>Value_Min&&...
            Measurement_Fotoresistor<Value_Value_Max && Activate_Right==0)
Activate_Right=1;
Activate_Left=0;
for Position_Servo=1.0:-0.1:0.0
    writePosition(Engine, Position_Servo);
    Current_Position=readPosition(Engine);
    Current_Position=Current_Position*180;

   fpritntf('posicion actual del motor:%d grados\n',Current_Position);
   pause(1);
end
    elseif(Measurement_Fotoresistor>Value_Min &&...
                Measurement_Fotoresistor<Value_Max&& Activate_Left==0)
   Activate_Right=0;
   Activate_Left=1;
   for position_servo=1.0:-0.1:0.0
       writePosition(Engine, Position_Servo);
       pause(1);
            
    Current_Position=readPosition(Engine);
    Current_Position=Current_Position*180;

   fpritntf('posicion actual del motor:%d grados\n',Current_Position);
   pause(1);
   end
    end
    
end
