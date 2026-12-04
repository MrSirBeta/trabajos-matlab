clc
clear
MCU=arduino("COM4","Uno"); %el primer parametro es un puerto de comunicacion le puedo asignar cualquiera, lo segundo es la board
% Aca se usa para comunicacion de entradas y salidas
Data_Inputs=string(["D9","D8","D7","D6","D10","D11"]); %son las entradas digitales 11 para imprimir 10 ambientador, Dip-Switch (6 7 8 9)
Data_Outputs=string(["D2","D3","D4","D5","D12","D13"]); %salidas a los leds, el 13 no se usa, pero es para que la matriz tenga el mismo tamaño
for i=1:length(Data_Inputs)
configurePin(MCU,Data_Inputs(i),'DigitalInput');
configurePin(MCU,Data_Outputs(i),'DigitalOutput');
end
% configurar la matriz de datos binarios
R=4; C=4;
Rows=1; Columns=1;
Matrix_Data=zeros(R,C);
while(true)
Enable_Pin10=readDigitalPin(MCU,Data_Inputs(5));
if Enable_Pin10==true
Code=0
%Leer el codigo de 4 bits desde el Dip-Switch
for i=1:length(Data_Inputs)-2
Bit_Value=ReadDigitalPin(MCU,Data_Inputs(i));
Code=bitset(Code,i,Bit_Value);
end
% Almacenar el codigo en la matriz de datos
Matrix_Data(Rows,Columns)=Code;
%Actualizar la posicion en la matriz de datos
Columns=Columns+1;
if Columns > C
Columns=1;
Rows=Rows+1;
if Rows > R
Rows=1; % opcional, si la matriz se llena, se inicia desde el principio
writeDigitalPin(MCU,Data_Outputs(5),1);
end
end
pause(0.1); %pausa para evitar lecturas erraticas
end
%lee el esado del pulsador de impresion
State_Pin11=readDigitalPin(MCU, Data_Imputs(6))
if State_Pin11==true
%imprimir la matriz en el commmand windows
disp('matriz de datos');
disp(Matrix_Data);
end
end
