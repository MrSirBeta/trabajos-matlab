clear
clc
Mcu=serialport('COM3',9600);
%Leer archivo de texto(.txt)
File_Text=fopen('NOTICE.txt','r'); %la r, significa permiso de lectura y el Texto.txt es el nombre del archivo en bloc de notas
Texto=fgets(File_Text); %Almacena el texto
fclose(File_Text); %cierra el archivo

%Dividirmos el texto en lineas
%Almacena cada linea en un formato de lista
%[1,2,3,4,5] donde cada numero es una linea
Lineas=splitlines(Texto); 

%Transmitir cada linea al Arduino
for i=1:length(Lineas)
    writeline(Mcu,Lineas{i});
    pause(2); %pausa para permitir que el texto se despliegue en el lcd
    configureTerminator(Mcu, "LF");  % LF = Line Feed (salto de línea \n)
end
clear Mcu;
