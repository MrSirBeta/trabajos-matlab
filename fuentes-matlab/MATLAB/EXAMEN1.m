clear 
clc
% Configuración del puerto serial
MCU = serialport('COM4', 9600);  % puerto donde está el Arduino )

% Crear la interfaz gráfica (GUI
Fig = figure('Position', [300, 250, 420, 500], 'Name', 'Control de PWM y Salidas Digitales con Arduino'); 

% Cargar la imagen del ITM
ITM_Logo = imread('Logo_ITM.png'); %La imagen debe estar en el mismo archivo del código

% Mostrar la imagen en el GUI
axes('Position', [0.08, 0.70, 0.30, 0.27]);  % Posición del gráfico [x, y, width, height]
imshow(ITM_Logo);  % Mostrar la imagen

% Título del sistema
uicontrol('Style', 'text', 'Position', [70, 300, 300, 35], 'String', ...
    'Sistema de Control de Salidas Digitales',... 
    'FontSize', 12, 'FontWeight', 'bold', 'BackgroundColor', get(Fig, 'Color'));

% Slider para controlar el PWM
Slider = uicontrol('Style', 'slider', 'Min', 0, 'Max', 255, 'Value', 128, ...
                   'Position', [200, 70, 35, 200]);

% Etiqueta para mostrar el valor del slider
Tag = uicontrol('Style', 'text', 'Position', [170, 280, 100, 20], 'String', 'Intensidad: 128');

% Botón para habilitar la salida digital 1
Button_1 = uicontrol('Style', 'togglebutton', 'String', 'Salida Digital 1', ...
                   'Position', [165, 20, 100, 40], 'Value', 0);

% Botón para habilitar la salida digital 2
%Button_2 = uicontrol('Style', 'togglebutton', 'String', 'Salida Digital 2', ...
                  % 'Position', [250, 50, 100, 40], 'Value', 0);

% Función para actualizar el valor del slider y enviar los datos al Arduino
Slider.Callback = @(src, event) Update_PWM(src, Tag, MCU);

% Función para manejar la salida digital 1
Button_1.Callback = @(src, event) Update_DigitalOutput(1, src.Value, MCU);

% Función para manejar la salida digital 2
%Button_2.Callback = @(src, event) Update_DigitalOutput(2, src.Value, MCU);

% Funciones para controlar el PWM y las salidas digitales
function Update_PWM(Slider, Tag, Serial_MCU)
    % Obtener el valor del slider
    PWM = round(Slider.Value);

    % Actualizar la etiqueta con el valor
    Tag.String = ['PWM: ', num2str(PWM)];

    % Enviar el valor del slider (control de PWM) al Arduino
    write(Serial_MCU, [1, PWM], "uint8");  % El primer byte indica que es el control PWM
end
% Funciones para controlar las salidas digitales
function Update_DigitalOutput(outputNumber, state, Serial_MCU)
    % Enviar el número de salida digital y el estado al Arduino
    write(Serial_MCU, [outputNumber + 1, state], "uint8");  % El primer byte identifica la salida digital
end

