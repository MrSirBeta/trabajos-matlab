clear;
clc;

% Configuramos la interfaz gráfica
figure('Name','Monitor de Temperatura con LM35','Position',[300 100 800 650]);

% Creamos los botones de control
Button_Storage_Temp = uicontrol("Style","pushbutton","String",...
    'STORAGE_DATA','FontSize',12,'FontWeight','bold','Position',[30,5,150,50],'Callback',@Storage);
Button_Plot_Data = uicontrol("Style","pushbutton","String",'GRAPHING','FontSize',12,...
    'FontWeight','bold','Position',[190,5,130,50],'Callback',@Plot_Data);
Button_Stop = uicontrol("Style","pushbutton","String",'STOP EXECUTION',...
    'FontSize',12,'FontWeight','bold','Position',[330,5,160,50],'Callback',@Stop_Program);
Button_High_Filter = uicontrol("Style","pushbutton","String",'FILTRO ALTO',...
    'FontSize',12,'FontWeight','bold','Position',[500,5,130,50],'Callback',@High_Filter);
Button_Low_Filter = uicontrol("Style","pushbutton","String",'FILTRO BAJO',...
    'FontSize',12,'FontWeight','bold','Position',[640,5,130,50],'Callback',@Low_Filter);

global Data;
global Storage_Flag;
global Stop_Flag;
global Plot_Count; % Contador de gráficas
global Filtered_Data; % Datos filtrados

Data = [];
Storage_Flag = false;
Stop_Flag = false;
Plot_Count = 0; % Inicializar contador de gráficas
Filtered_Data = []; % Inicializar vector para datos filtrados

MCU = serialport("COM3",9600);

while ~Stop_Flag
    if MCU.NumBytesAvailable > 0
        Data_str = readline(MCU);
        Aux_Data_Temp = str2double(Data_str);
        Data = [Data; Aux_Data_Temp];
        disp(['Temperatura: ', num2str(Aux_Data_Temp), '°C']);
    end
    pause(0.1);
end

disp('Ejecución Detenida!');

% Definición de las funciones Storage, Plot_Data, Stop_Program
function Storage(~,~)
    global Storage_Flag;
    Storage_Flag = true;
    disp('Almacenamiento de datos activado');
end

function Plot_Data(~,~)
    global Data Filtered_Data Storage_Flag;

    % Graficar datos originales
    subplot(2, 1, 1); % Dividir la ventana en 2 filas y 1 columna, graficar en la primera
    plot(Data, '-o');
    xlabel('Número de muestras');
    ylabel('Temperaturas (°C)');
    title('Gráfico de Temperaturas Originales');
    grid on;

    % Graficar datos filtrados
    subplot(2, 1, 2); % Graficar en la segunda
    plot(Filtered_Data, '-o');
    xlabel('Número de muestras filtradas');
    ylabel('Temperaturas (°C)');
    title('Gráfico de Temperaturas Filtradas');
    grid on;
    
    if Storage_Flag
        File_Name = 'Datos_Temperatura.xlsx';
        writematrix(Data, File_Name);
        disp(['Datos Almacenados en ', File_Name]);
    end
end

function Stop_Program(~,~)
    global Stop_Flag;
    Stop_Flag = true;
    disp('Botón de paro accionado. Deteniendo la ejecución...');
end

function High_Filter(~,~)
    global Data Filtered_Data;
    % Solicitar un valor al usuario
    valor_filtro = input('Ingrese el valor del filtro alto: ');
    
    % Inicializar el vector filtrado
    Filtered_Data = [];
    
    % Filtrar los datos mayores que el valor ingresado
    for i = 1:length(Data)
        if Data(i) > valor_filtro
            Filtered_Data = [Filtered_Data; Data(i)];
        end
    end
end

function Low_Filter(~,~)
    global Data Filtered_Data;
    % Solicitar un valor al usuario
    valor_filtro = input('Ingrese el valor del filtro bajo: ');
    
    % Inicializar el vector filtrado
    Filtered_Data = [];
    
    % Filtrar los datos menores que el valor ingresado
    for i = 1:length(Data)
        if Data(i) < valor_filtro
            Filtered_Data = [Filtered_Data; Data(i)];
        end
    end
end
