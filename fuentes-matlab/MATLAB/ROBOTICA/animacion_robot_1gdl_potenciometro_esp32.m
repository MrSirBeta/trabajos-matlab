% Robot 1-DOF controlado por potenciómetro (ESP32)
clc; 
clear; 
close all;                        

% ---------------- Parámetros del robot ----------------
L = 1;                                             % Longitud del brazo (m). 

% ------------------------- Configuramos el puerto Serial --------------------------
% Establece la comunicación serial con un tiempo máximo de espera (1 s).
MCU = serialport("COM6", 115200, "Timeout", 1);  
configureTerminator(MCU, "LF");
% Para descarta datos residuales en el buffer al iniciar la comunicación.
flush(MCU);                                            

% ------------------- Figura y elementos gráficos ------------------
figura = figure('Name','Robot 1-DOF controlado por Hardware', ...
             'NumberTitle','off');     
% Configuramos los ejes dentro de la figura.
Ejes = axes('Parent', figura);                         
hold(Ejes, 'on'); 
grid(Ejes, 'on'); 
axis(Ejes, 'equal'); % Recuerde que 'equal' evita deformaciones (escala 1:1 en X/Y).

% Límites de visualización según la longitud L.
xlim(Ejes, [-L, L]); 
ylim(Ejes, [-L, L]);              

brazo = plot(Ejes, [0, 0], [0, 0], 'r-o', ...         % Pre-crea el objeto gráfico del brazo:
            'LineWidth', 2, 'MarkerSize', 6);      % línea roja con marcador en el extremo (o).
texto = text(Ejes, 0.05, 0.9, '', ...                 % Texto superpuesto para mostrar angulo en grados.
            'Units','normalized', 'FontWeight','bold');

% --------- Variables para filtrado y estado de recepción ----------
angulo_filtrado = 0;                            % Ángulo filtrado.
alpha = 0.15;                                      % Suavizado extra. 0.15 da respuesta estable.
angulo_enviado = false;                    % Bandera: ¿ya llegó al menos un dato válido?

% ------------------------- Bucle principal ------------------------
while ishandle(figura)                            % Corre mientras la ventana no se cierre.
    if MCU.NumBytesAvailable > 0         % Esta sentencia evita bloqueos, si no hay datos aún.
        linea = readline(MCU );                   % Lee una línea completa hasta LF .
        linea = strtrim(linea);                         % Quita espacios y saltos de línea residuales.
        linea = strrep(linea, ',', '.');                

        angulo = str2double(linea);                   % Convierte texto a número y NaN si la línea es invalida.

        if ~isnan(angulo) && isfinite(angulo)    % Solo procesa si es un número válido.
            angulo_enviado = true;                    % Marca que ya hubo una lectura correcta.

            % Limitar a [-pi, pi] por si llega fuera de rango, esto por
            % seguridad

            if angulo < -pi
                angulo = -pi; 
            end
            if angulo >  pi
                angulo=  pi; 
            end

            % Filtro EMA adicional, suaviza parpadeos residuales
            angulo_filtrado = alpha*angulo + (1-alpha)*angulo_filtrado;

            % ------------- Cinemática directa (x, y) --------------
            x = L * cos(angulo_filtrado);                
            y = L * sin(angulo_filtrado);                

            % ------------- Actualización de datos de lectura ----------------
            set(brazo, 'XData', [0, x], 'YData', [0, y]); % Cambiar datos del mismo objeto.
            set(texto, 'String', sprintf('\\theta = %0.1f°', rad2deg(angulo_filtrado)));
            % Render incremental, garantiza mayor fluides y permite ocupar menos recursos de la CPU
            drawnow limitrate;                      
        end

    else
        pause(0.005);                               % pausa de 5 ms.
    end

    % Se genera un mensaje mientras no llegue la primera lectura válida:
    if ~angulo_enviado
        set(texto, 'String', 'Esperando datos del ESP32...');
        drawnow limitrate;
    end
end
