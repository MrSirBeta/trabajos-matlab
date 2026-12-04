%-----------------CODIGO MATLAB----------------------------
% %¿Qué es la Robótica?
% %La robotica es una disciplina que integra mecánica, elctrónica, control 
% %y programación, para diseñar máquinas que interactúan con su entorno
% %de manera autónoma o semiautónoma.
% %Los robots pueden tener diversas formas: brazos manipuladores
% %industriales,vehiculos autónomos,drones, robots humanoides y etc...
% %
% %Su objetivo es automatizar tareas repetitivas, peligrosas o que requieren
% %precisión.
% %****************Breve historia de la robótica***********************
% %Primer robot industrail (Unimate de George Devol-1954)
% %MIT desarrolla el robot "Shakey", que era capaz de tomar decisiones -1969
% %Los robots industriales se masifican en la industria automotriz - decada de los 80s
% %Los robots domesticos y humanoides (ASIMO) se masifican - 2000
% %Los avances en IA, visión por computadora y robótica colaborativa se
% %integran profundamente en la industria de manufactura y tecnologica. 
% 
% %Podias decir que la robótica está en constante evolución, impulsada 
% % por la necesidad de una mayor autonomía e inteligencia en las máquinas.
% 
% %Clasificación de los robots
% %Los robots se clasifican según:
% %*********Su movilidad:
% %Fijos(manipuladores industriales)
% %Móviles (diferenciales, omnidireccionales, car-like)
% %Aéreos, subacuaticos, humanoides
% 
% %********Su interacción:
% %Autónomos
% %Teleoperados
% %Colaborativos
% 
% %*******Su aplicación:
% %Industriales, médica, educativa, militar, doméstica y espacial.
% 
% %Componentes principales de un robot
% %Estructura mecánica (eslabones, ruedas, patas, etc)
% %Actuadores (motores eléctricos, servos, neumáticos)
% %Sensores (posición, velocidad, proximidad, visión, temperatura, etc...)
% %Controlador (algoritmos de control, microcontroladores o PC)
% %Fuentes de energía
% 
% %Para la simulación podemos utilizar:
% %Matlab que es una herramienta superpoderosa para simular, analizar y
% %visualizar sistemas robóticos.
% %Robotics System toolbox
% %Simulink + Simscape Multibody
% %ROS Toolbox
% %Computer Vision Toolbox
% 
% %***************************************************************************************
% %Ejercicio_1: Robot con 1 Grado de Libertad (1-DOF)
% %Objetivo: Comprender cinemática directa y mover el extremo a un punto deseado
% %con velocidad de movimiento controlada (lineal en el extremo).
% %Velocidad: se interpreta como lineal del extremo (m/s); internamente se
% %convierte a 𝜔 = 𝑣 /𝐿  (rad/s). 
% % Punto objetivo: si no cae exactamente en
% %el círculo de radio 𝐿, se proyecta al punto alcanzable más cercano.
% % Ángulo inicial: por defecto Theta_0 = 0° (brazo apuntando al eje +X), pero lo puedes cambiar en la ventana.
% 
% clc;  clear;  close all;
% 
% % -- Parámetros del robot --
% L = 1; % Longitud del brazo (m)
% 
% % -- Trayectoria de referencia (circunferencia alcanzable) --
% theta_ref = linspace(-pi, pi, 400);
% x_ref = L*cos(theta_ref);
% y_ref = L*sin(theta_ref);
% 
% figure('Name','1-DOF: destino y velocidad'); 
% plot(x_ref, y_ref, 'b--','LineWidth',1.5); hold on; axis equal; grid on;
% xlabel('X (m)'); ylabel('Y (m)');
% title('Espacio alcanzable (1-DOF) y movimiento hacia el objetivo');
% xlim([-L-0.1, L+0.1]); ylim([-L-0.1, L+0.1]);
% 



%---------------------------------------------------------------
% Robot 1-DOF con selección de punto objetivo y control de velocidad
% - Click en la circunferencia para fijar el punto destino
% - Selección de ángulo inicial
% - Velocidad angular (deg/s) o lineal (m/s)
% - Sentido automático (arco más corto), CCW o CW
% - Muestra longitud de arco recorrida en tiempo real
%---------------------------------------------------------------

clc; clear; close all;

rad2deg_ = @(x) (180/pi).*x;
deg2rad_ = @(x) (pi/180).*x;
wrapToPiLocal = @(a) atan2(sin(a), cos(a));  % Normaliza un ángulo a [-pi, pi] 
                                                                        % usando identidades trigonométricas.
% Por qué: No depender de funciones de toolboxes (ej., rad2deg no está en todas).
% Para qué: Asegurar compatibilidad y manejo correcto de ángulos.                                                                     

% Parámetros del robot
L = 10;                                               % Longitud del brazo [m]
thetaCirc = linspace(0, pi, 400);    % Malla para dibujar la circunferencia
xCirc = L*cos(thetaCirc);
yCirc = L*sin(thetaCirc);


%Qué: L: longitud del brazo (radio del círculo de trabajo).
% thetaCirc: 400 ángulos uniformes en [−𝜋,𝜋].
% xCirc, yCirc: coordenadas del círculo de radio L.
% Por qué: Necesitamos el contorno para que el estudiante visualice la trayectoria posible del extremo.
% Para qué: Base gráfica sobre la que se selecciona el punto objetivo y se anima el movimiento.



% Figura e instrucciones
fig = figure('Name','Robot 1-DOF - Selección de objetivo','NumberTitle','off');
plot(xCirc, yCirc, 'b', 'LineWidth', 2); hold on; axis equal; grid on;
xlabel('X (m)'); ylabel('Y (m)');
xlim([-L-0.1, L+0.1]); ylim([-L-0.1, L+0.1]);
plot(0,0,'k+'); % origen
title({'Haga clic en el punto objetivo sobre la circunferencia', ...
       'Luego se solicitarán ángulo inicial, tipo de velocidad y sentido'});
%figure(...): crea una figura con nombre personalizado y sin “NumberTitle”.
%xlim, ylim: margina ±0.1 m para estética.
%title({...}): título en dos líneas usando celda de cadenas.

% ===========================
% 1) Selección de punto destino desde el ESP32
% ===========================

puerto = "COM6";  
baud = 115200;

disp('Esperando conexión con el ESP32...');
MCU = serialport(puerto, baud, "Timeout", 5);
configureTerminator(MCU, "LF");
flush(MCU);

disp('Esperando coordenadas (x, y) desde el ESP32...');
xc = NaN; yc = NaN;

while isnan(xc) || isnan(yc)
    if MCU.NumBytesAvailable > 0
        linea = readline(MCU);
        linea = strtrim(linea);
        linea = strrep(linea, ',', ' '); % por si vienen separadas por coma
        data = str2num(linea); %#ok<ST2NM>

        if numel(data) == 2
            xc = data(1);
            yc = data(2);
        end
    end
    pause(0.05);
end

fprintf('Coordenadas recibidas: x = %.4f, y = %.4f\n', xc, yc);

r = hypot(xc, yc);
if r == 0
    r = eps;
end
xc = L * xc / r;
yc = L * yc / r;

hTarget = plot(xc, yc, 'ko', 'MarkerFaceColor', 'y', 'MarkerSize', 8);
theta_target = atan2(yc, xc);


% ===========================
% 2) Parámetros de movimiento: ángulo inicial, velocidad y sentido
% ===========================
% Ángulo inicial (grados)
% cuadro de diálogo para introducir texto; aquí, el ángulo inicial en grados.
ansInit = inputdlg({'Ángulo inicial (grados, -180 a 180):'}, ...
                   'Parámetros iniciales', 1, {'0'});
%si el usuario cancela, se sale con un mensaje.
if isempty(ansInit), disp('Cancelado por el usuario.'); return; end
theta0 = deg2rad_(str2double(ansInit{1})); %convierte el texto a número y 
                                                                    % pasa grados a radianes para cálculos.
% Por qué: El usuario puede preferir pensar en grados, 
% pero el motor trigonométrico del script trabaja en radianes.
% Para qué: Establecer θ₀ (estado inicial) de forma amigable.


% Tipo de velocidad
%cuadro simple con opciones; devuelve 1 o 2 (o 0 si cierran).
mode = menu('Tipo de velocidad', ...
            'Velocidad angular (deg/s)', ...
            'Velocidad lineal (m/s)');
%Por qué: Dos formas de especificar rapidez: angular o lineal.
%Para qué: Flexibilizar didácticamente la relación v–ω.

if mode == 0
     disp('Cancelado por el usuario.'); 
     return; 
end

if mode == 1
    ansW = inputdlg({'Velocidad angular (deg/s, positiva):'}, ...
                    'Velocidad angular', 1, {'45'});
    if isempty(ansW), disp('Cancelado por el usuario.'); return; end
    w_mag = deg2rad_(max(eps, abs(str2double(ansW{1}))));   % rad/s
else
    ansV = inputdlg({'Velocidad lineal (m/s, positiva):'}, ...
                    'Velocidad lineal', 1, {'0.2'});
    if isempty(ansV), disp('Cancelado por el usuario.'); return; end
    v_mag = max(eps, abs(str2double(ansV{1})));             % m/s
    w_mag = v_mag / L;                                      % rad/s equivalente
end

% Si elige angular: pide ω en deg/s, asegura positividad con abs y max(eps, ...), 
% convierte a rad/s con deg2rad_.
% Si elige lineal: pide v en m/s, la hace positiva y calcula la ω equivalente con ω=v/L.
%  Por qué: abs + max(eps, ...) evitan signos indeseados y division por cero más adelante.
% Convertir todo a rad/s homogeneiza el cálculo temporal.
% Para qué: Poder animar el movimiento a la velocidad deseada, independientemente 
% de cómo la exprese el usuario.


% Sentido de giro
%dirOpt: 1 = automático (arco más corto), 2 = sentido antihorario (CCW, +), 3 = horario (CW, −).
dirOpt = menu('Sentido de giro', ...
              'Automático (arco más corto)', ...
              'CCW (+)', ...
              'CW (-)');
if dirOpt == 0
    disp('Cancelado por el usuario.'); 
    return; 
end
% Por qué: A veces se requiere imponer sentido (p. ej., por cableado, zonas prohibidas).
% Para qué: Control explícito sobre el signo de la rotación.


% ===========================
% 3) Cálculo del arco a recorrer (delta) y tiempo total
% ===========================
switch dirOpt
%Automático: calcula la diferencia y la normaliza a [−π,π] para obtener el arco mínimo (con signo).
    case 1 % Automático: arco más corto
        d = theta_target - theta0;
        delta = wrapToPiLocal(d);            % en [-pi, pi]
%CCW: impone un Δθ positivo; si el objetivo está “antes” de θ₀, suma 2π para recorrer por +.
    case 2 % CCW (+)
        if theta_target >= theta0
            delta = theta_target - theta0;
        else
            delta = theta_target - theta0 + 2*pi;
        end
  %CW: impone un Δθ negativo; si el objetivo está “después” de θ₀, resta 2π para recorrer por −.
    case 3 % CW (-)
        if theta_target <= theta0
            delta = theta_target - theta0;
        else
            delta = theta_target - theta0 - 2*pi;
        end
end
% Por qué: Los ángulos son periódicos; hay varias rutas entre dos orientaciones. 
% Se decide la que corresponde.
% Para qué: delta es la orden de movimiento angular a ejecutar (con signo).

% Velocidad angular efectiva (con signo según dirección)
%w_eff: da a la magnitud w_mag el signo correcto (según delta).
w_eff = sign(delta) * w_mag;
%T: tiempo total = distancia angular / rapidez angular (siempre positivo).
%max(eps, ...): evita división por cero si por error se pasara ω=0.
T = abs(delta) / max(eps, abs(w_eff));       % tiempo total [s]
% Por qué: La animación necesita saber cuánto dura el movimiento.
% Para qué: Cronometrar el barrido y discretizar el tiempo.


% ===========================
% 4) Animación del movimiento y cómputo de longitud de arco
% ===========================
% Dibuja el brazo en la posición inicial
% Dibuja el brazo como un segmento desde el origen hasta (𝐿cos𝜃,𝐿sin𝜃), con marcador en la punta.
hArm = plot([0, L*cos(theta0)], [0, L*sin(theta0)], 'r-o', ...
            'LineWidth', 2, 'MarkerSize', 6);
% Por qué: Visualización inicial clara del estado.
% Para qué: Tener un handle (hArm) para actualizar el brazo sin redibujar todo.

% Línea que muestra el arco ya recorrido
hArc = plot(nan, nan, 'm-', 'LineWidth', 2);

% Línea radial hacia el objetivo
plot([0, xc], [0, yc], 'k--');

% Trayectoria angular en el tiempo (discretización)
dt = 0.02;                                 % paso de animación (s)
N  = max(1, ceil(T/dt));
t  = linspace(0, T, N+1);
theta_traj = theta0 + w_eff * t;
theta_traj(end) = theta0 + delta;          % asegurar llegada exacta

% Animar
for k = 1:numel(theta_traj)
    th = theta_traj(k);

    % Actualiza brazo
    set(hArm, 'XData', [0, L*cos(th)], 'YData', [0, L*sin(th)]);

    % Actualiza arco recorrido desde theta0 hasta th
    ths = linspace(theta0, th, 120);
    set(hArc, 'XData', L*cos(ths), 'YData', L*sin(ths));

    % Longitud de arco recorrida hasta el instante k
    s_curr = L * abs(th - theta0);

    % Título con datos en tiempo real (° Unicode)
    title(sprintf('θ = %5.1f° | s = %.4f m | t = %.2f s', ...
          rad2deg_(th), s_curr, t(k)));

    drawnow;
end

% ===========================
% 5) Resultados finales
% ===========================
s_total = L * abs(delta);  % longitud de arco recorrida [m]
theta_ini_deg = rad2deg_(theta0);
theta_tar_deg = rad2deg_(theta_target);

% Etiquetas para el sentido (celda de char -> compatible con fprintf %s)
labelsSentido = {'Auto (corto)','CCW (+)','CW (-)'};
sentidoTxt    = labelsSentido{dirOpt};

% Mensajes en consola
fprintf('\n==== RESULTADOS ====\n');
fprintf('Punto objetivo proyectado: (%.4f, %.4f) m\n', xc, yc);
fprintf('Ángulo inicial:   %8.3f°\n', theta_ini_deg);
fprintf('Ángulo objetivo:  %8.3f°\n', theta_tar_deg);
fprintf('Sentido:          %s\n', sentidoTxt);
fprintf('Vel. angular:     %.4f rad/s (%.2f deg/s)\n', abs(w_mag), rad2deg_(abs(w_mag)));
fprintf('Tiempo total:     %.4f s\n', T);
fprintf('Arco recorrido:   %.6f m\n', s_total);

% Etiqueta final en la figura
txt = sprintf('Arco total = %.4f m | Tiempo = %.2f s', s_total, T);
annotation('textbox',[0.15 0.82 0.7 0.1], 'String', txt, ...
           'EdgeColor','none','HorizontalAlignment','center','FontWeight','bold');

clear MCU;
