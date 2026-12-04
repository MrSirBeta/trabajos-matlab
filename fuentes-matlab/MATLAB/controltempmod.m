clear
clc

%Configuramos la interfaz gráfica
figure('Name','Monitor de Temperatura con LM35')

%Creamos los botones de control 
%------------------------------------------------------------------------------------------------------
%Boton de almacenamiento de datos 
Button_Storage_Temp = uicontrol("Style","pushbutton","String",...
    'STORAGE_DATA','FontSize',12,'FontWeight','bold','Position',[30,50,150,50],'Callback',@Storage);
%Boton de generar grafica
Button_Plot_Data = uicontrol("Style","pushbutton","String",'GRAPHING','FontSize',12,...
    'FontWeight','bold','Position',[210,50,130,50],'Callback',@Plot_Data);
%Boton para detener la ejecución del programa
Button_Stop = uicontrol("Style","pushbutton","String",'STOP EXECUTION',...
    'FontSize',12,'FontWeight','bold','Position',[370,50,160,50],'Callback',@Stop_Program);

%Definimos las variables globales
global Data; %Declaramos la variable 'Data', para almacenar los datos de temperatura
global Storage_Flag; %Declaramos la variable 'Storage_Flag' para indicar si los datos van a ser almacenados
global Stop_Flag; %Declaramos la variable 'Stop_Flag' que indica que el bucle principal deje de ejecutarse

Data = []; %Inicializamos la variable vectorial Data
Storage_Flag = false; %Se inicializa la bandera como false, indicando que no se almacenarán datos por defecto
Stop_Flag = false; %Se inicializa la bandera como false, lo que significa que el bucle principal continuará

MCU = serialport("COM5",9600); % Configuramos el puerto serial

%Bucle principal
while ~Stop_Flag %El bucle se ejecuta mientras sea false, lo que significa que la ejecución no se ha detenido
    if MCU.NumBytesAvailable > 0 %Comprueba si hay datos disponibles en el puerto serial
        %Leer la línea de datos del Arduino
        Data_str = readline(MCU); %Leer el dato de temperatura enviado desde el Arduino
        Aux_Data_Temp = str2double(Data_str); %Convertir el texto a número

        %Agregamos los datos de temperatura al vector Data
        Data = [Data; Aux_Data_Temp]; %Concatenamos el nuevo dato de temperatura al final del vector Data

        %Imprimimos los datos en la consola
        disp(['Temperatura: ', num2str(Aux_Data_Temp), '°C'])
    end
    pause(0.1); %Pausa la ejecución durante 0.1 segundos para evitar la sobrecarga del sistema
end

disp('Ejecución Detenida!');

%Definición de las funciones Storage, Plot_Data, Stop_Program

%Callback para almacenar los datos
function Storage(~,~)
    global Storage_Flag; %Declaramos la bandera para poder modificarla
    Storage_Flag = true; %Cambia la bandera a true, para indicar que se puede almacenar datos
    disp('Almacenamiento de datos activado');
end

%Callback para graficar los datos
function Plot_Data(~,~)
    global Data Storage_Flag; % Declara las variables Data y Storage_Flag para acceder a su contenido en esta función
    
    if isempty(Data) % Comprueba si el vector Data está vacío
        disp('No hay datos disponibles para graficar');
        return; % Termina la ejecución de esta función si no hay datos
    end

    % Crear una nueva figura
    figure;
    
    % Definir un arreglo de ejes para los subplots
    ax = gobjects(3, 1); % Crear un arreglo de objetos gráficos para los 3 subgráficos

    % Bucle para crear 3 subgráficos con diferentes configuraciones
    for m = 1:3 % m varía de 1 a 3 para cada subplot
        ax(m) = subplot(3, 1, m); % Crear el subplot en la posición correspondiente
        plot(ax(m), Data, '-o'); % Graficar en el eje correspondiente
        xlabel(ax(m), 'Número de muestras');
        ylabel(ax(m), 'Temperatura (°C)');
        title(ax(m), ['Gráfico de Temperatura LM35 - Subplot ', num2str(m)]);
        grid(ax(m), 'on'); % Habilitar la cuadrícula en cada subgráfico
    end
    
    % Almacenar los datos en un archivo Excel si la bandera Storage_Flag está activada
    if Storage_Flag
        File_Name = 'Datos_Temperatura.xlsx';
        writematrix(Data, File_Name);
        disp(['Datos almacenados en ', File_Name]);
    end
end
