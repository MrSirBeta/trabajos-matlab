%% Robot_Lineal_XY.m
% Simulación de un robot lineal cartesiano XY (2 GDL traslacionales)
% --------------------------------------------------------------------------------------------
clc;                         
clear;             
close all;        
                  
%% ---------------------- 1) PARÁMETROS DEL ROBOT -------------------------
longitud_X = 0.40;       % Por qué: definimos el tamaño útil del eje X en metros (espacio físico).
                                    %Para qué: limitar y escalar la animación y validaciones de puntos.

longitud_Y = 0.30;       % Por qué: tamaño útil del eje Y (metros).
                                   %Para qué: igual que X, nos da el  área de trabajo  rectangular.

limites_X = [0, longitud_X];   % Por qué: límites mínimos y máximos aceptables en X.
                                              %Para qué: validar que los puntos de paso no salgan del área.

limites_Y = [0, longitud_Y];   % Por qué: límites en Y.
                                              %Para qué: misma función que en X para el eje vertical.

%% ---------------- 2) RESTRICCIONES DE MOVIMIENTO ------------------------
velocidad_max = 0.30;    % Por qué: velocidad máxima física/segura (m/s) sobre el tramo.
                                        %Para qué: construir el perfil de velocidad (trapezoidal o triangular).

aceleracion_max = 1.00;  % Por qué: límite de aceleración del actuador/estructura (m/s^2).
                                         %Para qué: modelar aceleración y frenado realistas y evitar saltos.

tiempo_muestreo = 0.005; % Por qué: periodo de discretización de la simulación (5 ms).
                                          %Para qué: definir resolución temporal para cálculo y animación.

%% ---------------------- 3) PUNTOS DE PASO (TRAYECTORIA) -----------------
puntos_de_paso = [ ... %Por qué: describimos la ruta con coordenadas (X,Y).
    0.05  0.05 ;              %Para qué: el robot seguirá estos puntos en orden, recta a recta.
    0.35  0.05 ;
    0.35  0.25 ;
    0.05  0.25 ;
    0.05  0.05 ];             % Cierra el recorrido volviendo al inicio.

% Validación de límites (asegura seguridad/realismo de la simulación)
assert(all(puntos_de_paso(:,1) >= limites_X(1) & puntos_de_paso(:,1) <= limites_X(2)), ...
    'Algunos puntos de paso exceden los límites en X.'); % Por qué: prevenir errores y salidas del área.
                                                         %Para qué: avisar al usuario si define puntos inválidos.

assert(all(puntos_de_paso(:,2) >= limites_Y(1) & puntos_de_paso(:,2) <= limites_Y(2)), ...
    'Algunos puntos de paso exceden los límites en Y.'); % Por qué/Para qué: misma idea para Y.

%% ---- 4) PLANIFICACIÓN: PERFIL TRAPEZOIDAL ESCALAR POR CADA TRAMO -------
tiempo_total = [];           % Por qué: inicializamos contenedores para concatenar cada tramo.
pos_X = []; pos_Y = [];  %Para qué: almacenar la trayectoria completa en X e Y.
velocidad = []; aceleracion = []; % Por qué: guardar perfiles cinemáticos para graficar y analizar.
indice_tramo = [];                     %Para qué: (opcional) identificar a qué tramo pertenece cada muestra.

acumulador_tiempo = 0;   %Por qué: llevar la “hora” global cuando concatenamos tramos.
                                          %Para qué: que el tiempo no reinicie en cada segmento.

for k = 1:size(puntos_de_paso,1)-1           % Por qué: iterar cada tramo entre puntos consecutivos.
    punto_inicial = puntos_de_paso(k,   :).'; %Para qué: punto de partida del tramo (columna 2x1).
    punto_final   = puntos_de_paso(k+1, :).'; %Para qué: punto de llegada del tramo (columna 2x1).

    vector_tramo  = punto_final - punto_inicial; % Por qué: vector dirección del movimiento.
    distancia     = norm(vector_tramo);          %Para qué: longitud del tramo, base del perfil s(t).

    if distancia < 1e-9             %Por qué: evitar divisiones por cero o movimientos nulos.
        continue;                      %Para qué: si dos puntos coinciden, saltamos ese tramo.
    end

    % Generar el perfil escalar s(t): 0 → distancia con límites de v y a
    [tiempo_local, s, v, a] = perfil_trapezoidal(distancia, velocidad_max, aceleracion_max, tiempo_muestreo);
    %Por qué: el perfil trapezoidal (o triangular) modela acel., crucero y frenado físicos.
    %Para qué: obtener posición, velocidad y aceleración ESCALAR sobre la línea del tramo.

    % Asegurar vectores FILA para concatenación sin errores
    tiempo_local = tiempo_local(:)'; s = s(:)'; v = v(:)'; a = a(:)'; 
    %Por qué: MATLAB concatena en horizontal con [A, B]; ambos deben ser 1xN.
    %Para qué: evitar el error “Dimensions of arrays being concatenated...”.

    % Dirección unitaria del tramo
    direccion = vector_tramo / distancia;  %Por qué: normalizar nos da solo la orientación (módulo 1).
                                           %Para qué: proyectar s(t) a X e Y con escalamiento correcto.

    % Proyección a coordenadas XY: p(t) = p0 + direccion * s(t)
    posicion = punto_inicial + direccion * s;  %Por qué: “s” avanza sobre la recta del tramo.
                                               %Para qué: convertir el escalar s en coordenadas 2D.
    x_tramo = posicion(1,:);                   %Por qué: separar X para guardar y graficar.
    y_tramo = posicion(2,:);                   % Para qué: separar Y.

    % Concatenar resultados globales (sumando el offset de tiempo acumulado)
    tiempo_total = [tiempo_total, acumulador_tiempo + tiempo_local]; %Por qué: continuidad temporal.
    pos_X = [pos_X, x_tramo];                   %Para qué: trayectoria completa en X.
    pos_Y = [pos_Y, y_tramo];                   %Para qué: trayectoria completa en Y.
    velocidad = [velocidad, v];                 %Por qué/Para qué: para análisis cinemático.
    aceleracion = [aceleracion, a];             % idem.
    indice_tramo = [indice_tramo, k*ones(1, numel(tiempo_local))]; %Por qué: referencia de tramo (útil para depurar).

    acumulador_tiempo = tiempo_total(end); %Por qué: actualizar el “reloj” global.
                                           %Para qué: que el siguiente tramo empiece donde terminó el anterior.
end

% Convertir a columnas para graficar cómodo con plot(t, x, ...)
t = tiempo_total.'; 
x = pos_X.'; 
y = pos_Y.'; 
v = velocidad.'; 
a = aceleracion.';
%Por qué: muchos comandos de gráfica esperan vectores columna.
%Para qué: evitar advertencias y simplificar los llamados a plot().

%% --------------------------- 5) GRÁFICAS -------------------------------
figura = figure('Name','Simulación Robot Lineal XY','Color','w','Position',[100 100 1000 560]);
%Por qué: crear una ventana de figura clara y amplia.
%Para qué: ver a la vez la animación y las señales temporales.

% Subfigura izquierda: plano XY + animación
ejes_xy = subplot(1,2,1);                 %Por qué: dividir la figura en 1 fila, 2 columnas.
hold(ejes_xy,'on'); grid(ejes_xy,'on'); box(ejes_xy,'on'); 
%Para qué: mantener elementos, mostrar cuadriculado y borde para lectura visual.

plot(ejes_xy, puntos_de_paso(:,1), puntos_de_paso(:,2), 'o--', 'LineWidth', 1.2, 'DisplayName','Puntos de paso');
%Por qué: visualizar los puntos objetivo y el orden de conexión.
%Para qué: que el estudiante entienda la ruta que se pretende seguir.

trayectoria = plot(ejes_xy, x(1), y(1), '-', 'LineWidth', 1.5, 'DisplayName','Trayectoria');
%Por qué: trazo que se irá actualizando con la posición recorrida.
%Para qué: ver la ruta efectivamente seguida a medida que avanza el tiempo.

carro = plot(ejes_xy, x(1), y(1), 's', 'MarkerSize', 10, 'MarkerFaceColor',[0.3 0.3 0.3], 'DisplayName','Carro');
%Por qué: marcador de la posición instantánea del efector.
%Para qué: identificar dónde está “el robot” en cada instante.

xlabel(ejes_xy,'X (m)'); ylabel(ejes_xy,'Y (m)'); title(ejes_xy,'Área de trabajo');
%Por qué: etiquetar ejes/título da contexto físico (unidades en metros).
%Para qué: reforzar interpretación metrológica.

xlim(ejes_xy, limites_X); ylim(ejes_xy, limites_Y); axis(ejes_xy,'equal');
%Por qué: fijar límites y relación 1:1 en X/Y evita deformaciones.
%Para qué: que lo que vemos sea proporcional a la realidad.

legend(ejes_xy,'Location','best');  %Por qué: identificar elementos del gráfico.
                                    %Para qué: didáctica/claridad.

% Dibujar contorno del área de trabajo
plot(ejes_xy, [limites_X(1) limites_X(2) limites_X(2) limites_X(1) limites_X(1)], ...
               [limites_Y(1) limites_Y(1) limites_Y(2) limites_Y(2) limites_Y(1)], 'k-');
%Por qué: referencia visual del “marco” de operación.
%Para qué: verificar que la trayectoria cae dentro del área permitida.

% Subfiguras derechas: señales temporales
eje1 = subplot(3,2,2);                 %Por qué: reservar 3 paneles verticales a la derecha.
plot(eje1, t, x, 'LineWidth',1.2); grid(eje1,'on');
ylabel(eje1,'X (m)'); title(eje1,'Posición en X');
%Para qué: analizar cómo evoluciona X con el tiempo y validar perfiles suaves.

eje2 = subplot(3,2,4);
plot(eje2, t, y, 'LineWidth',1.2); grid(eje2,'on');
ylabel(eje2,'Y (m)'); title(eje2,'Posición en Y');
%Para qué: análisis análogo en el eje Y.

eje3 = subplot(3,2,6);
yyaxis(eje3,'left');  plot(eje3, t, v, 'LineWidth',1.2); ylabel(eje3,'|v| (m/s)');
yyaxis(eje3,'right'); plot(eje3, t, a, 'LineWidth',1.2,'LineStyle','--'); ylabel(eje3,'|a| (m/s^2)');
grid(eje3,'on'); xlabel(eje3,'Tiempo (s)'); title(eje3,'Velocidad y Aceleración');
%Por qué: usar dos ejes Y permite comparar magnitudes con diferentes unidades.
%Para qué: observar el típico perfil trapezoidal/triangular y sus aceleraciones.

%% ---------------------------- 6) ANIMACIÓN ------------------------------
disp('Iniciando animación...'); %Por qué: feedback en consola.
                               %Para qué: saber cuándo arranca/termina.

for i = 1:numel(t)                       %Por qué: recorrer cada instante simulado.
    set(trayectoria, 'XData', pos_X(1:i), 'YData', pos_Y(1:i)); %Para qué: dibujar la trayectoria recorrida.
    set(carro, 'XData', pos_X(i), 'YData', pos_Y(i));           %Para qué: mover el marcador del robot.
    drawnow;                                                     %Por qué: refrescar la figura en pantalla.
                                                                 %Para qué: ver la animación fluida.
end
disp('Animación finalizada.');          %Por qué: notificar término.
                                        %Para qué: marcar cierre de simulación.

%% ---------------------- 7) FUNCIÓN LOCAL: PERFIL TRAPEZOIDAL ------------
function [tiempo, posicion, velocidad, aceleracion] = perfil_trapezoidal(distancia, vmax, amax, Ts)
    %Por qué: encapsulamos el cálculo del perfil s(t)→(posición, velocidad, aceleración).
    %Para qué: reutilizarlo en cada tramo y mantener el código organizado.

    if distancia <= 0
        %Por qué: manejo de borde (no hay recorrido).
        %Para qué: devolver ceros y tipos correctos (vectores columna).
        tiempo = 0; posicion = 0; velocidad = 0; aceleracion = 0;
        tiempo = tiempo(:); posicion = posicion(:); velocidad = velocidad(:); aceleracion = aceleracion(:);
        return;
    end

    tiempo_acel = vmax/amax;                 %Por qué: tiempo necesario para alcanzar vmax.
    distancia_acel = 0.5*amax*tiempo_acel^2; %Para qué: distancia recorrida durante la aceleración.

    if 2*distancia_acel <= distancia
        % PERFIL TRAPEZOIDAL: acel → crucero → frenado
        distancia_crucero = distancia - 2*distancia_acel;   %Por qué: lo que queda para ir a velocidad constante.
        tiempo_crucero = distancia_crucero / vmax;          %Para qué: duración del tramo a velocidad constante.
        tiempo_total = 2*tiempo_acel + tiempo_crucero;      %Por qué: sumar las 3 fases.
        tiempo = (0:Ts:tiempo_total).';                     %Para qué: vector de tiempo columna.

        posicion = zeros(size(tiempo));  %Por qué: preasignar mejora desempeño y claridad.
        velocidad = zeros(size(tiempo)); %Para qué: almacenar cada muestra.
        aceleracion = zeros(size(tiempo));

        for i = 1:numel(tiempo)                  %Por qué: calcular muestra a muestra.
            ti = tiempo(i);
            if ti <= tiempo_acel                 % Fase 1: Aceleración
                aceleracion(i) =  amax;         %Por qué: a(t) constante positiva.
                velocidad(i) =  amax*ti;        %Para qué: v(t) = a* t (crece lineal).
                posicion(i) =  0.5*amax*ti^2;   %Para qué: s(t) = 1/2 a t^2 (parábola).
            elseif ti <= tiempo_acel + tiempo_crucero    % Fase 2: Crucero
                aceleracion(i) =  0;            %Por qué: a=0 → velocidad constante.
                velocidad(i) =  vmax;           %Para qué: mantener la velocidad límite.
                posicion(i) =  distancia_acel + vmax*(ti - tiempo_acel); %Por qué: s=ccte + v*(t - t0).
            else                                 % Fase 3: Frenado simétrico
                td = ti - (tiempo_acel + tiempo_crucero); %Por qué: tiempo relativo desde que frena.
                aceleracion(i) = -amax;         %Para qué: desaceleración constante.
                velocidad(i) =  vmax - amax*td; %Por qué: v decrece linealmente.
                posicion(i) =  distancia_acel + distancia_crucero + (vmax*td - 0.5*amax*td^2);
                %Para qué: integrar velocidad en la fase de frenado.
            end
        end
    else
        % PERFIL TRIANGULAR: no alcanza vmax (trayecto corto)
        v_pico = sqrt(distancia*amax);          %Por qué: de D = v^2/amax → v = sqrt(D*amax).
        tiempo_acel = v_pico/amax;              %Para qué: acelera hasta v_pico y frena simétrico.
        tiempo_total = 2*tiempo_acel;           %Por qué: dos fases simétricas.
        tiempo = (0:Ts:tiempo_total).';

        posicion = zeros(size(tiempo));
        velocidad = zeros(size(tiempo));
        aceleracion = zeros(size(tiempo));

        for i = 1:numel(tiempo)
            ti = tiempo(i);
            if ti <= tiempo_acel                 % Fase 1: Aceleración
                aceleracion(i) =  amax;
                velocidad(i) =  amax*ti;
                posicion(i) =  0.5*amax*ti^2;
            else                                 % Fase 2: Frenado
                td = ti - tiempo_acel;
                aceleracion(i) = -amax;
                velocidad(i) =  v_pico - amax*td;
                posicion(i) =  0.5*amax*tiempo_acel^2 + (v_pico*td - 0.5*amax*td^2);
            end
        end
    end

    % Saneamiento numérico (evitar pequeños sobrepasos por redondeo)
    posicion = min(max(posicion,0), distancia); %Por qué: clamp a [0, D].
    velocidad = max(velocidad,0);               %Para qué: evitar negativos residuales en v.
end
