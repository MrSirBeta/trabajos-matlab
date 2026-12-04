% clc
% clear
% Mcu=serialport('COM3',9600);
% % Creamos la figura y el boton
% Fig=uifigure('Name','Control Pin_Out');
% Button=uibutton(Fig,'Text','Activar Pin_Out','Position',[225,200,100,50]);
% Slider=uicontrol("style","slider","Min",0,"Max",255,"Value",128,"Position",[100 80 200 40]);
% 
% % % Tag para mostrar el valor del slider 
% Tag=uicontrol("Style","text","Position",[150 120 100 20],"String",'Signal PWM');
% % 
% % % Funcion para actualizar el valor del slider y enviar los datos al Arduino
% Slider.Callback=@(src,event) Update_Signal_PWM(src,Tag,MCU);
% % 
% function Update_Signal_PWM(Slider,Tag,MCU_Arduino)
% % %Se obtiene el valor del slider
% Signal_PWM=round(Slider.Value);
% % 
% % % Actualizamos el Tag con el valor 
% Tag.String=['Signal PWM: ',num2str(Signal_PWM)];
% % % se envia el valor por el puerto serial como byte al Arduino
% write(MCU_Arduino,Signal_PWM,"uint8");
% %creamos una funcion de callbacj para el boton
% end 
% Button.ButtonPushedFcn=@(Button,event) Toggle_Pin_Out(Mcu, Button);
% %funcion para activar o desactivar el Pin_Out
% function Toggle_Pin_Out(Mcu,Button)
% if strcmp(Button.Text,'Activar Pin_Out')
%     Button.Text='Desactivar Pin_Out';
%     write(Mcu,'1','char'); %enviar '1' para activar Pin_Out
% else
%     Button.Text='Activar Pin_Out';
%     write(Mcu,'0','char'); %enviar '0' para desactivar Pin_Out
% end
% end
% 
% % Creamos la interfaz grafica (GUI)
% %Fig=figure("Position",[300 300 400 200],"Name",'Control salida PWM');
% 
% % % Creamos el Slider para el control de salida PWM
% % Slider=uicontrol("style","slider","Min",0,"Max",255,"Value",128,"Position",[100 80 200 40]);
% % 
% % % Tag para mostrar el valor del slider 
% % Tag=uicontrol("Style","text","Position",[150 120 100 20],"String",'Signal PWM');
% % 
% % % Funcion para actualizar el valor del slider y enviar los datos al Arduino
% % Slider.Callback=@(src,event) Update_Signal_PWM(src,Tag,MCU);
% % 
% % function Update_Signal_PWM(Slider,Tag,MCU_Arduino)
% % %Se obtiene el valor del slider
% % Signal_PWM=round(Slider.Value);
% % 
% % % Actualizamos el Tag con el valor 
% % Tag.String=['Signal PWM: ',num2str(Signal_PWM)];
% % % se envia el valor por el puerto serial como byte al Arduino
% % write(MCU_Arduino,Signal_PWM,"uint8");
% %end

clc;
clear;

% Conexión con el puerto serie
Mcu = serialport('COM4', 9600);

% Creamos la figura y configuramos las propiedades básicas
Fig = uifigure('Name', 'Control Pin_Out');

% Creamos el botón y definimos su posición
Button = uibutton(Fig, 'Text', 'Activar Pin_Out', 'Position', [125, 200, 100, 50]);

% Creamos el slider y configuramos su posición
Slider = uislider(Fig, 'Limits', [0 255], 'Value', 128, 'Position', [100, 100, 300, 3]);

% Etiqueta para mostrar el valor del slider
Tag = uilabel(Fig, 'Position', [180, 140, 100, 20], 'Text', 'Signal PWM: 128');

% Función para actualizar el valor del slider y enviar los datos al Arduino
Slider.ValueChangedFcn = @(src, event) Update_Signal_PWM(src, Tag, Mcu);

% Función callback para el botón
Button.ButtonPushedFcn = @(btn, event) Toggle_Pin_Out(Mcu, btn);

% Función que se llama cuando se cambia el valor del slider
function Update_Signal_PWM(Slider, Tag, Mcu_Arduino)
    % Se obtiene el valor del slider
    Signal_PWM = round(Slider.Value);
    
    % Actualizamos la etiqueta con el valor
    Tag.Text = ['Signal PWM: ', num2str(Signal_PWM)];
    
    % Se envía el valor por el puerto serial como byte al Arduino
    write(Mcu_Arduino, Signal_PWM, "uint8");
end

% Función para activar o desactivar el Pin_Out con el botón
function Toggle_Pin_Out(Mcu, Button)
    if strcmp(Button.Text, 'Activar Pin_Out')
        Button.Text = 'Desactivar Pin_Out';
        write(Mcu, '1', 'char'); % Enviar '1' para activar Pin_Out
    else
        Button.Text = 'Activar Pin_Out';
        write(Mcu, '0', 'char'); % Enviar '0' para desactivar Pin_Out
    end
end
