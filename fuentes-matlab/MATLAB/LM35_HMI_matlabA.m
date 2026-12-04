clear
clc
%Configuración interfaz gráfica
Figura('Name','Monitor de Temperatura con LM35')

%Creamos los botones de control 
%--------------------------------------------------
%Boton de almacenamiento de datos
Button_Storage_Temp=uicontrol("Style","pushbutton","String",'Almacenamiento de Datos','Position',[50,50,120,50],'Callback',@Storage);
%Boton de generar grafica
Button_Plot_Data=uicontrol("Style","pushbutton","String",'Graficar','Position',[200,50,120,50],'Callback',@Plot_Data);
%Boton para detener la ejecución del programa
Button_Stop=uicontrol("Style","pushbutton","String",'Detener Ejecución','Position',[350,50,120,50],'Callback',@Stop_Program);
%Definimos las variables globales 
global Data; %Declaramos la variable Data, para almacenar los datos de temperatura 
global Storage_Flag; %Declaramos la variable Storage_Flag para indicar si los datos van a ser almacenados 
global Stop_Flag;%Declaramos la variable Stop_Flag que indica que el bucle principal deje de ejecutarse 

Data=[]; % inicializamos la lista Data
Storage_Flag=false; %se inicializa la bandera como false, indicando que no se almacenarán datos por defecto
Stop_Flag=false; %Se inicializa la bandera como false, para lo que significa que el bucle principal continuará 

MCU=serialport("COM3",9600);

%Bucle principal
while~Stop_Flag %El bucle se ejecuta mientras sea false, lo que significa que la ejecucion no se ha detenido
  if MCU.NumBytesAvailable>0 %comprueba si hay datos disponibles en el puerto serial 
      % si hay datos disponibles, ejecuta el siguiente bloque de codigo 
      % leer la linea de datos del arduino

      Data_str=readline(MCU); %La funcion readline permite leer una linea de texto del puerto serial
      % ese texto contiene el dato de temperaruta enviado desde el arduino
      Aux_Data_Temp=str2double(Data_str);
      % Agregamos los datos de temperatura al vector data 
      Data=[Data;Aux_Data_Temp]; % Utilizamos la concatenacion para agregar el nuevo valor de temperatura al final del vector Data

      %cada nuevo valor se añade como una nueva fila a la matriz
% Imprimimos los datos en la consola 
disp(['Temperatura: ',num2str(Data),'°C'])

  end % fin del if
end % fin del while
disp('Ejecución detenida!');

%Definición de las funciones Storage, Plot_Data, Stop_Program
%Callback para almacenar los datos

function Storage(~,~)
global Storage_Flag; %declaramos la bandera para poderla modificar 
Storage_Flag=true; % cambia la bandera a true, para indicar que se puede almacenar datos
disp('Almacenamiento de datos activado');
end

%callback para graficar los datos
function Plot_Data(~,~)
global Data Storage_Flag; %Declara las variables Data y Storage_Flag para acceder a su contenido en esta función

if isempty(Data) % comprueba si el vector Data esta vacio
    % si esta vacio muestra un mensaje y sale de la funcion
    disp('No hay datos disponibles para graficar')
    return; % termina la ejecución de esta función si no hay datos
end

%Graficar los datos
figure;
plot(Data,'-o');
xlabel('Numero de muestras')
ylabel('Temperatura (°c)')
title('Grafico de temperaturas LM35')

if Storage_Flag
    File_Name='Datos_Temperatura.xlsx';
    writematrix(Data,File_Name);
    disp(['Datos almacenados en ',File_Name]);
end
end

%callback para detener el programa
function Stop_Program(~,~)
global Stop_Flag;
Stop_Flag=true;
disp('Boton de paro accionado. Deteniendo la ejecución...');
end


