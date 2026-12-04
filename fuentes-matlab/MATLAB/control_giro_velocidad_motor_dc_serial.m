clc
clear
MCU = serialport("COM8",9600);%Configuramos la comunicación serial con el Arduino

%Ciclo para la ejecución del programa
while (true)
    disp('Control de Giro y Velocidad Motor DC');
    disp('Ingrese:')
    disp('F ----> Adelante')
    disp('B ----> Atras')
    disp('S ----> Parar')
    disp('E ----> Salir del programa')
    Command = input('----> : ','s');
    %Enviar comandos de control por serial al Arduino
    if(Command == 'E')
        disp('Detencion del Motor y finalizacion del programa...');
        write(MCU,'S','char'); %Detener el Motor antes de salir del programa
        break;
    elseif(Command == 'F' || Command == 'B')
        %Si el comando es adelante o atras, solicitar el ingreso del porcentaje de
        %velocidad
        Percentage = input('Ingrese la velocidad del Motor (0 a 100%): ');
        %Validar que el procentaje esté en el rango permitido
        if(Percentage >= 0 && Percentage <=100)
            %Convertir el porcentaje a un valor PWM (0 a 255)
            Speed = round((Percentage / 100) * 255);
            %Envío del comando de control y velocidad 
            write(MCU,Command,'char');
            pause(0.1); %Pausa para asegurar la recepción
            write(MCU,num2str(Speed),"string");%Envío de la velocidad como cadena
        else
            disp('Porcentaje fuera de rango. Intente de nuevo');
        end
    elseif(Command == 'S')
        %Comando de detencion del Motor
        write(MCU,Command,'char');
    else
        disp('Comando no valido. Intente de nuevo');
    end
end
%Cerrar  la comunicacion 
clear MCU;



















