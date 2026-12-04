% toma de muestras de temperatura en tiempo real usando un LM35 y arduino uno

clc
clear
Mcu = arduino("COMX","Uno");
%Configuración del periodo de muestreo
Sampling_Period = 1; %Unidad en segundos
%Configuración del tiempo de muestreo
Total_Time = 5; % Unidad en segundos
%Obtener la hora y fecha de inicio de la muestra
Start_Date = datestr(now,'yyyy-mm-dd');
Start_Time = datestr(now,'HH-MM-SS');
%Crear el nombre del archivo en Excel
File_Name = ['Data_Analog_',Start_Date,'_',Start_Time,'.xlsx'];
%Imprimir mensaje de inicio
disp('Iniciando toma de muestras...');
%Calculamos el número total de muestras
Number_Of_Samples = Total_Time / Sampling_Period;
%Inicializamos el vector para almacenar los datos
Data = zeros(Number_Of_Samples,1);
%Graficar los datos tomados
figure;
xlabel('Tiempo(s)');
ylabel('Voltaje(V)');
hold on
% Lectura y almacenamiento de datos
for i = 1:Number_Of_Samples
    %Lectura de la señal analógica desde el pin A0
    Value = readVoltage(Mcu,'A0');
    %Imprimir el valor en command Windows para mostrar una tabla de muestra
    %vs voltaje
    disp(['Sample',num2str(i),' : ',num2str(Value),'V']);
    %Almacenamiento de datos de voltaje
    Data(i) = Value;
    %Graficamos en tiempo real
    plot((1:i)*Sampling_Period,Data(1:i),'--rs','LineWidth',2,'MarkerEdgeColor','k',...
        'MarkerFaceColor','g','MarkerSize',10);
    pause(Sampling_Period);
end
%Imprimir mensaje de finalización
disp('Toma de muestras finalizada...');
%Agregamos fecha y hora a los datos
Date_Time = repmat({[Start_Date,'',Start_Time]},Number_Of_Samples,1);
Number_Of_Samples = (1:Number_Of_Samples);
Info_Data = [Date_Time,num2cell(Number_Of_Samples),num2cell(Data)];
%Creamos la tabla con los datos, fecha / hora y número de muestras
Data_Table = array2table(Info_Data,"VariableNames",{'Date_Time','Number_Of_Samples',...
    'Voltaje_V'});
%Almacenamiento de los datos en un archivo de Excel
writetable(Data_Table,File_Name);
%Offline Arduino
clear Mcu;
