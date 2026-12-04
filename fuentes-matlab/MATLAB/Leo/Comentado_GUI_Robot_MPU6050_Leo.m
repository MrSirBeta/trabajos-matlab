function GUI_Robot_MPU6050_Leo
% -------------------------------------------------------------
% Esta es la definición de una FUNCIÓN en MATLAB.
% El nombre del archivo .m debe coincidir con este nombre.
% Cuando en la línea de comandos escribes:
%      GUI_Robot_MPU6050_Leo
% se ejecuta TODO el código que está dentro de esta función.
% Aquí se construye una interfaz gráfica (GUI) para:
% - Conectar a un ESP32 por Bluetooth.
% - Mostrar datos de la IMU MPU6050.
% - Controlar un robot por botones (adelante, atrás, giro, etc.).
% - Dibujar rutas en un plano y enviarlas al robot como waypoints.
% - Generar trayectorias muestra a muestra y enviarlas en bloques.
% -------------------------------------------------------------

    %===========================
    % 0) CONFIG BLUETOOTH
    %===========================
    % Aquí definimos el nombre del dispositivo Bluetooth al que nos queremos
    % conectar y el canal (similar a un "puerto" lógico).
    % Debe coincidir EXACTAMENTE con el nombre que usa el ESP32 en su código.
    NOMBRE_BT = "RobotMPU6050";   % Nombre visible del dispositivo Bluetooth
    CANAL_BT  = 1;                % Canal RFCOMM (similar a un número de puerto serie)

    %===========================
    % 1) ESTADO COMPARTIDO
    %===========================
    % En MATLAB, una forma muy cómoda de compartir información entre funciones
    % internas (callbacks) es usar una estructura (struct).
    % Creamos "estado" para guardar ahí TODO lo que queremos recordar:
    % - conexión
    % - posición del robot
    % - rutas
    % - handles (referencias) a elementos de la interfaz, etc.
    estado = struct();  % Creamos la estructura "estado" vacía

    % Información de comunicación
    estado.puertoSerial   = [];   % Aquí guardaremos el objeto Bluetooth si logramos conectarnos
    estado.conectado      = false;% Booleano: true si estamos conectados, false si no

    % Velocidades lógicas (PWM) para control manual.
    % Estas NO son velocidades físicas (m/s), sino "intensidad" para los motores (0..255).
    estado.velBase        = 180;  % Valor base para avanzar o retroceder (PWM)
    estado.velGiro        = 160;  % Valor para girar sobre el eje (PWM)

    % Pose del robot (posición y orientación).
    % Estos valores vienen del ESP32, pero aquí los inicializamos en 0.
    estado.posX           = 0;    % Posición X en metros
    estado.posY           = 0;    % Posición Y en metros
    estado.anguloYaw      = 0;    % Orientación (yaw) en radianes. 0 = orientación inicial

    % Ruta dibujada por el usuario.
    % El usuario hace clics en el plano y vamos guardando esos puntos.
    estado.rutaX          = [];   % Vector con coordenadas X de la ruta
    estado.rutaY          = [];   % Vector con coordenadas Y de la ruta
    estado.rutaPlot       = [];   % Handle (referencia) al gráfico de la ruta
    estado.dibujandoRuta  = false;% Indica si el modo "dibujar ruta" está activo o no

    % Visualizador de pasos (trayectoria muestra a muestra).
    % A partir de la ruta de puntos "grandes" generamos una secuencia de puntos "pequeños".
    estado.Ts             = 0.005;    % Tiempo de muestreo fijo de la trayectoria (en segundos)
    estado.trayX_k        = [];       % Coordenadas X de la trayectoria muestra-a-muestra
    estado.trayY_k        = [];       % Coordenadas Y de la trayectoria muestra-a-muestra
    estado.Nmuestras      = 0;        % Número total de muestras generadas
    estado.blockSize      = 200;      % Tamaño de bloque de muestras que se envía al ESP32
    estado.numPuntosRecibidos = 0;    % Contador de muestras recibidas desde el ESP32 (para debug)

    % Manejadores gráficos (referencias a objetos de la GUI).
    % Aquí iremos guardando cosas como:
    % - El triangulito que representa el robot.
    % - La línea de su trayectoria.
    % - Los ejes de la gráfica.
    % - El área de texto donde se muestran mensajes (log).
    estado.robotPatch     = [];       % Triángulo del robot
    estado.trayectoria    = [];       % Línea que muestra por dónde ha pasado el robot
    estado.ejesAnim       = [];       % Objeto "axes" (ejes de la gráfica)
    estado.areaLog        = [];       % Área de texto de registro (log)

    %===========================
    % 2) VENTANA PRINCIPAL
    %===========================
    % Aquí creamos la ventana principal de la GUI.
    % uifigure: crea una ventana moderna (App Designer style).
    % 'Name': texto que aparece en la barra de título.
    % 'Position': [x y ancho alto] en píxeles.
    ventana = uifigure( ...
        'Name','Control Robot MPU6050 - ESP32 (Bluetooth directo)', ...
        'Position',[100 100 1100 600]);

    % uigridlayout: nos permite organizar la ventana en filas y columnas.
    % Aquí creamos un grid de 2 filas y 3 columnas.
    gl = uigridlayout(ventana,[2 3]);
    % Altura de cada fila:
    %  - '1x' significa que ocupa 1 parte
    %  - '2x' significa que ocupa 2 partes (el doble de altura que la fila 1).
    gl.RowHeight   = {'1x','2x'};
    % Anchura de cada columna: las tres columnas tienen el mismo tamaño.
    gl.ColumnWidth = {'1x','1x','1x'};

    %===========================
    % 3) PANEL DATOS MPU6050
    %===========================
    % Creamos un "panel" para agrupar controles relacionados.
    % Este panel irá en la fila 1 del grid y abarcará las 3 columnas.
    panelDatos = uipanel(gl, ...
        'Title','Datos MPU6050 (filtrados)', ... % Título del panel
        'FontWeight','bold');                   % Texto del título en negrita
    panelDatos.Layout.Row    = 1;       % Fila 1
    panelDatos.Layout.Column = [1 3];   % Columnas de la 1 a la 3 (todas)

    % Dentro del panel, creamos otro grid (4 filas, 4 columnas) para
    % colocar etiquetas y campos numéricos de los datos de la IMU.
    glDatos = uigridlayout(panelDatos,[4 4]);
    glDatos.RowHeight   = {30,30,30,30};        % 4 filas de 30 píxeles de alto
    glDatos.ColumnWidth = {80,'1x',80,'1x'};    % Alterna columnas estrechas (etiquetas) y flexibles (campos)

    % A partir de aquí creamos etiquetas (uilabel) y campos numéricos (uieditfield)
    % para mostrar valores de aceleración, giro y temperatura.

    % Campo de ax (aceleración en eje X, en g)
    uilabel(glDatos,'Text','ax (g):');           % Texto a la izquierda
    campo_ax = uieditfield(glDatos,'numeric', ...% Campo numérico
        'Editable','off', ...                    % El usuario no puede escribir aquí
        'Value',0);                              % Valor inicial 0

    % Campo de ay
    uilabel(glDatos,'Text','ay (g):');
    campo_ay = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    % Campo de az
    uilabel(glDatos,'Text','az (g):');
    campo_az = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    % Campos gx, gy, gz (giroscopio en grados/segundo)
    uilabel(glDatos,'Text','gx (°/s):');
    campo_gx = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    uilabel(glDatos,'Text','gy (°/s):');
    campo_gy = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    uilabel(glDatos,'Text','gz (°/s):');
    campo_gz = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    % Campo de temperatura
    uilabel(glDatos,'Text','Temp (°C):');
    campo_temp = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    % Guardamos las referencias a estos campos dentro de "estado".
    % Así, otros trozos de código (callbacks) podrán actualizar sus valores.
    estado.campo_ax   = campo_ax;
    estado.campo_ay   = campo_ay;
    estado.campo_az   = campo_az;
    estado.campo_gx   = campo_gx;
    estado.campo_gy   = campo_gy;
    estado.campo_gz   = campo_gz;
    estado.campo_temp = campo_temp;

    %===========================
    % 4) PANEL CONTROL MANUAL
    %===========================
    % En este panel colocamos los botones para controlar manualmente el robot:
    % Adelante, atrás, izquierda, derecha y stop.
    panelControl = uipanel(gl, ...
        'Title','Control Manual Robot', ...
        'FontWeight','bold');
    panelControl.Layout.Row    = 2;     % Fila 2 (parte inferior)
    panelControl.Layout.Column = 1;     % Columna 1 (izquierda)

    % Grid interno del panel: 4 filas x 3 columnas.
    glCtrl = uigridlayout(panelControl,[4 3]);
    glCtrl.RowHeight   = {40,40,40,40}; % Cada fila de 40 píxeles
    glCtrl.ColumnWidth = {'1x','1x','1x'};

    % Botón FWD (adelante).
    % Cuando se presiona, se llama a la función "enviarVelocidad" con
    % las dos ruedas a velBase (avanzar)
    botonFWD = uibutton(glCtrl,'Text','FWD', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( estado.velBase, estado.velBase ));
    botonFWD.Layout.Row    = 1; % Fila 1
    botonFWD.Layout.Column = 2; % Columna 2 (centro)

    % Botón LEFT (izquierda): una rueda hacia atrás y la otra hacia adelante.
    botonLEFT = uibutton(glCtrl,'Text','LEFT', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( -estado.velGiro, estado.velGiro ));
    botonLEFT.Layout.Row    = 2;
    botonLEFT.Layout.Column = 1;

    % Botón STOP: detiene el robot (velocidad 0 en ambas ruedas).
    botonSTOP = uibutton(glCtrl,'Text','STOP', ...
        'FontWeight','bold', ...
        'BackgroundColor',[1 0.5 0.5], ... % Color de fondo rojizo
        'ButtonPushedFcn',@(~,~) enviarVelocidad( 0, 0 ));
    botonSTOP.Layout.Row    = 2;
    botonSTOP.Layout.Column = 2;

    % Botón RIGHT (derecha).
    botonRIGHT = uibutton(glCtrl,'Text','RIGHT', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( estado.velGiro, -estado.velGiro ));
    botonRIGHT.Layout.Row    = 2;
    botonRIGHT.Layout.Column = 3;

    % Botón BWD (atrás).
    botonBWD = uibutton(glCtrl,'Text','BWD', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( -estado.velBase, -estado.velBase ));
    botonBWD.Layout.Row    = 3;
    botonBWD.Layout.Column = 2;

    % Campo para cambiar velBase desde la GUI.
    uilabel(glCtrl,'Text','Vel Base:','HorizontalAlignment','right');
    campoVelBase = uieditfield(glCtrl,'numeric', ...
        'Value',estado.velBase, ...
        'ValueChangedFcn',@(src,~) actualizarVelBase(src.Value));
    campoVelBase.Layout.Row    = 3;
    campoVelBase.Layout.Column = 1;

    % Campo para cambiar velGiro.
    uilabel(glCtrl,'Text','Vel Giro:','HorizontalAlignment','right');
    campoVelGiro = uieditfield(glCtrl,'numeric', ...
        'Value',estado.velGiro, ...
        'ValueChangedFcn',@(src,~) actualizarVelGiro(src.Value));
    campoVelGiro.Layout.Row    = 3;
    campoVelGiro.Layout.Column = 3;

    % Botón STOP ROUTE: manda un comando CMD:STOP al ESP32 (detener ruta).
    botonStopRuta = uibutton(glCtrl,'Text','STOP ROUTE', ...
        'FontWeight','bold', ...
        'BackgroundColor',[1 0.7 0.7], ...
        'ButtonPushedFcn',@(~,~) enviarComandoSimple('STOP'));
    botonStopRuta.Layout.Row    = 4;
    botonStopRuta.Layout.Column = [1 3]; % Ocupa las 3 columnas

    %===========================
    % 5) PANEL ANIMACIÓN + RUTA
    %===========================
    % Este panel contiene:
    % - Un plano XY donde se dibuja la ruta y la trayectoria real del robot.
    % - Botones para activar modo "dibujar ruta" y enviar la ruta.
    panelAnim = uipanel(gl, ...
        'Title','Plano (ruta deseada y trayectoria real)', ...
        'FontWeight','bold');
    panelAnim.Layout.Row    = 2; % Fila 2
    panelAnim.Layout.Column = 2; % Columna 2 (centro)

    % Grid dentro del panel: 2 filas (ejes arriba, botones abajo).
    glAnim = uigridlayout(panelAnim,[2 1]);
    glAnim.RowHeight = {'4x','fit'};   % La fila 1 ocupa más espacio (4x)

    % Creamos los ejes donde se dibuja el plano X-Y.
    ejesAnim = uiaxes(glAnim);
    title(ejesAnim,'Plano X-Y');          % Texto encima del gráfico
    xlabel(ejesAnim,'X (m)');             % Etiqueta eje X
    ylabel(ejesAnim,'Y (m)');             % Etiqueta eje Y
    axis(ejesAnim,[-1 1 -1 1]);           % Límites: X [-1,1], Y [-1,1]
    axis(ejesAnim,'equal');               % Escala igual en ambos ejes
    grid(ejesAnim,'on');                  % Malla visible
    hold(ejesAnim,'on');                  % Permite dibujar varias curvas sin borrar las anteriores

    % Inicializamos la línea de trayectoria real del robot.
    % Empezamos con un solo punto (0,0),
    % se irá alargando conforme vayan llegando datos.
    estado.trayectoria = plot(ejesAnim, estado.posX, estado.posY, ...
        'LineWidth',1,'HitTest','off','PickableParts','none');

    % Definimos el triángulo que representa el robot.
    % Estas coordenadas están en un sistema local, centrado en el robot.
    robotBase = [ ...
         0.05   0.00;  % Punta del robot (frente)
        -0.05  -0.03;  % Parte trasera izquierda
        -0.05   0.03]; % Parte trasera derecha
    estado.robotBase = robotBase;

    % Calculamos las coordenadas iniciales del triángulo en el mundo,
    % sumando la posición actual (posX,posY) a cada vértice.
    coordsIniciales  = robotBase + [estado.posX estado.posY];

    % Creamos el "patch" del robot (un polígono relleno).
    estado.robotPatch = patch(ejesAnim, ...
        coordsIniciales(:,1), coordsIniciales(:,2), ...
        [0.2 0.8 0.2], ...   % Color verde (RGB)
        'HitTest','off','PickableParts','none');

    hold(ejesAnim,'off');          % Ya no necesitamos seguir en modo hold on aquí
    estado.ejesAnim = ejesAnim;    % Guardamos referencia a los ejes en el estado

    % Panel para los botones de ruta (debajo del eje)
    panelRutaBtns = uigridlayout(glAnim,[1 2]);
    panelRutaBtns.ColumnWidth = {'1x','1x'};  % Dos botones iguales en anchura

    % Botón que activa / desactiva el modo de dibujar la ruta con el mouse
    botonModoRuta = uibutton(panelRutaBtns,'Text','Modo dibujar ruta', ...
        'ButtonPushedFcn',@callbackModoRuta);

    % Botón que envía la ruta dibujada al robot como WAYPOINTS.
    % (PATH_START, WP, PATH_GO)
    botonEnviarRuta = uibutton(panelRutaBtns,'Text','Enviar ruta (WAYPOINTS)', ...
        'ButtonPushedFcn',@callbackEnviarRutaWaypoints); %#ok<NASGU>

    %===========================
    % 6) PANEL LOG + VISUALIZADOR DE PASOS
    %===========================
    % Este panel (columna 3) contiene:
    % - Un área de texto para mostrar mensajes de log.
    % - Un subpanel para el "visualizador de pasos".
    panelLog = uipanel(gl, ...
        'Title','Registro / Debug + Visualizador de pasos', ...
        'FontWeight','bold');
    panelLog.Layout.Row    = 2;
    panelLog.Layout.Column = 3;

    glLog = uigridlayout(panelLog,[2 1]);
    glLog.RowHeight = {'2x','1x'};  % Arriba log, abajo visualizador

    % Área de texto donde se muestran mensajes (como consola dentro de la GUI).
    areaLog = uitextarea(glLog, ...
        'Editable','off', ...    % El usuario no puede modificarlo
        'Value',{'Esperando conexión Bluetooth automática...'}); % Texto inicial
    estado.areaLog = areaLog;    % Guardamos el handle en estado

    % Subpanel para el "Visualizador de pasos"
    panelProf = uipanel(glLog, ...
        'Title','Visualizador de pasos', ...
        'FontWeight','bold');
    panelProf.Layout.Row    = 2;
    panelProf.Layout.Column = 1;

    glProf = uigridlayout(panelProf,[3 3]);
    glProf.RowHeight   = {30,30,'1x'};
    glProf.ColumnWidth = {80,'1x','1x'};

    % ---- Fila 1: Ts (muestra) y N gen (número de muestras generadas) ----
    uilabel(glProf,'Text','Ts (s):','HorizontalAlignment','right');
    campoTs = uieditfield(glProf,'numeric', ...
        'Value',estado.Ts, ...
        'Editable','off');  % Ts no se cambia desde la GUI
    campoTs.Layout.Row    = 1;
    campoTs.Layout.Column = 2;

    uilabel(glProf,'Text','N gen:','HorizontalAlignment','right');
    campoNmuestras = uieditfield(glProf,'numeric', ...
        'Editable','off', ...
        'Value',0);             % Inicialmente no hay muestras generadas
    campoNmuestras.Layout.Row    = 1;
    campoNmuestras.Layout.Column = 3;

    % ---- Fila 2: COUNT (tamaño de bloque) y N recv (puntos recibidos) ----
    uilabel(glProf,'Text','COUNT:','HorizontalAlignment','right');
    campoBlock = uieditfield(glProf,'numeric', ...
        'Value',estado.blockSize, ...
        'Editable','off');      % Tamaño de bloque se fija en el código
    campoBlock.Layout.Row    = 2;
    campoBlock.Layout.Column = 2;

    uilabel(glProf,'Text','N recv:','HorizontalAlignment','right');
    campoNrecv = uieditfield(glProf,'numeric', ...
        'Editable','off', ...
        'Value',0);             % Contador de muestras recibidas desde ESP32
    campoNrecv.Layout.Row    = 2;
    campoNrecv.Layout.Column = 3;

    % ---- Fila 3: botones para a) enviar trayectoria en bloques, b) CMD:START ----
    uilabel(glProf,'Text','');  % Celda vacía para mantener la cuadrícula

    % Botón que genera la trayectoria interna y la envía por bloques CMD:TRAY_BLOQUE
    botonEnviarTray = uibutton(glProf,'Text','Enviar (CMD:TRAY_BLOQUE)', ...
        'ButtonPushedFcn',@callbackEnviarTrayectoriaBloques);
    botonEnviarTray.Layout.Row    = 3;
    botonEnviarTray.Layout.Column = 2;

    % Botón que envía CMD:START para que el robot empiece a seguir la trayectoria cargada
    botonStart = uibutton(glProf,'Text','CMD:START', ...
        'ButtonPushedFcn',@(~,~) enviarComandoSimple('START'));
    botonStart.Layout.Row    = 3;
    botonStart.Layout.Column = 3;

    % Guardamos los campos del visualizador en el estado.
    estado.campoTs        = campoTs;
    estado.campoNmuestras = campoNmuestras;
    estado.campoBlockSize = campoBlock;
    estado.campoNrecv     = campoNrecv;

    % Guardamos toda la estructura "estado" dentro de la propiedad UserData de la ventana.
    % (Puedes recuperarla con "ventana.UserData")
    ventana.UserData = estado;

    %===========================
    % 7) CONEXIÓN BLUETOOTH
    %===========================
    % Intentamos conectarnos al dispositivo Bluetooth "RobotMPU6050" en el canal 1.
    agregarLog('Intentando conexión Bluetooth (nuevo objeto)...');
    try
        % Creamos un NUEVO objeto Bluetooth cada vez que se abre la GUI.
        bt = bluetooth(char(NOMBRE_BT), CANAL_BT);  % char() convierte string en char array
        agregarLog('Creado nuevo objeto bluetooth (sin reutilizar workspace).');

        % Indicamos que el terminador de línea será "LF" = Line Feed = '\n'
        configureTerminator(bt,"LF");
        % Indicamos que cada vez que llegue una línea completa, se llame a "callbackLecturaSerial".
        configureCallback(bt,"terminator",@callbackLecturaSerial);

        % Si todo sale bien, guardamos el objeto y marcamos que estamos conectados.
        estado.puertoSerial = bt;
        estado.conectado    = true;

        agregarLog(['Conectado por Bluetooth a ' char(NOMBRE_BT) ...
                    ' (canal ' num2str(CANAL_BT) ').']);
    catch ME
        % Si hay algún error (por ejemplo, el dispositivo no está disponible),
        % lo indicamos en el log y dejamos el estado como "no conectado".
        estado.puertoSerial = [];
        estado.conectado    = false;
        agregarLog(['No se pudo conectar automáticamente: ' ME.message]);
    end

    % ==========================================================
    % 8) CALLBACKS
    % A partir de aquí definimos funciones internas (subfunciones)
    % que se usan como callbacks: es decir, se ejecutan cuando
    % pasa algo (ejemplo: llega un dato por Bluetooth, se pulsa un botón, etc.)
    % ==========================================================

    function callbackLecturaSerial(src,~)
        % ------------------------------------------------------
        % Esta función se ejecuta AUTOMÁTICAMENTE cada vez que
        % llega una línea completa por Bluetooth.
        %
        % El ESP32 envía:
        %   - 10 valores: ax,ay,az,gx,gy,gz,temp,posX,posY,yawRad
        %   - ó 3 valores: posX,posY,yawRad
        %
        % Esta función:
        % 1) Lee la línea.
        % 2) Decide si son 10 o 3 valores.
        % 3) Actualiza los campos de la GUI y la pose del robot.
        % 4) Actualiza la animación (trayectoria + triangulito).
        % ------------------------------------------------------
        try
            % readline lee hasta encontrar el terminador de línea (LF) configurado.
            % strtrim elimina espacios en blanco al principio y al final.
            linea = strtrim(readline(src));
            if isempty(linea)
                % Si la línea está vacía, no hacemos nada.
                return;
            end

            % Dividimos la línea por comas, obteniendo un array de strings.
            partes  = split(linea, ',');
            % Número de valores que llegaron.
            nval    = numel(partes);
            % Convertimos cada string a número (double).
            valores = str2double(partes);

            % Si alguno de los valores es NaN (no número), descartamos la línea.
            if any(isnan(valores))
                return;
            end

            % Inicializamos variables locales con los últimos valores conocidos.
            % Así, si llegan solo 3 valores, mantenemos las aceleraciones y giros previos.
            ax_g   = estado.campo_ax.Value;
            ay_g   = estado.campo_ay.Value;
            az_g   = estado.campo_az.Value;
            gx_dps = estado.campo_gx.Value;
            gy_dps = estado.campo_gy.Value;
            gz_dps = estado.campo_gz.Value;
            tempC  = estado.campo_temp.Value;
            posX   = estado.posX;
            posY   = estado.posY;
            yawRad = estado.anguloYaw;

            % Si llegan 10 valores, interpretamos que son:
            % ax, ay, az, gx, gy, gz, temp, posX, posY, yawRad
            if nval == 10
                ax_g   = valores(1);
                ay_g   = valores(2);
                az_g   = valores(3);
                gx_dps = valores(4);
                gy_dps = valores(5);
                gz_dps = valores(6);
                tempC  = valores(7);
                posX   = valores(8);
                posY   = valores(9);
                yawRad = valores(10);

                % Actualizamos campos numéricos en la GUI.
                estado.campo_ax.Value   = ax_g;
                estado.campo_ay.Value   = ay_g;
                estado.campo_az.Value   = az_g;
                estado.campo_gx.Value   = gx_dps;
                estado.campo_gy.Value   = gy_dps;
                estado.campo_gz.Value   = gz_dps;
                estado.campo_temp.Value = tempC;

            % Si llegan 3 valores, interpretamos que son: posX,posY,yawRad
            elseif nval == 3
                posX   = valores(1);
                posY   = valores(2);
                yawRad = valores(3);
            else
                % Si no es ni 10 ni 3, no sabemos interpretarlo -> salimos.
                return;
            end

            % Guardamos la pose actualizada en "estado".
            estado.posX      = posX;
            estado.posY      = posY;
            estado.anguloYaw = yawRad;

            % Incrementamos contador de muestras recibidas (debug).
            estado.numPuntosRecibidos = estado.numPuntosRecibidos + 1;
            if isvalid(estado.campoNrecv)
                estado.campoNrecv.Value = estado.numPuntosRecibidos;
            end

            % Llamamos a la función que actualiza el dibujo en el plano.
            actualizarAnimacionRobot();

        catch ME
            % Si algo falla en este callback, lo mostramos en el log.
            agregarLog(['Error en callbackLecturaSerial: ' ME.message]);
        end
    end

    function actualizarAnimacionRobot()
        % ------------------------------------------------------
        % Esta función:
        % - Añade el nuevo punto (posX,posY) a la trayectoria.
        % - Actualiza la forma y posición del triángulo del robot
        %   según su orientación (anguloYaw).
        % ------------------------------------------------------
        ejes = estado.ejesAnim; % No se usa directamente aquí, pero lo dejamos por si se amplía.

        % --- Actualizar trayectoria histórica ---
        if isvalid(estado.trayectoria)
            % Leemos los vectores X e Y actuales de la línea.
            X = estado.trayectoria.XData;
            Y = estado.trayectoria.YData;

            % Añadimos un nuevo punto al final (última posición del robot).
            X(end+1) = estado.posX;
            Y(end+1) = estado.posY;

            % Para que no crezca indefinidamente, limitamos a 5000 puntos.
            if numel(X) > 5000
                X = X(end-4999:end); % Tomamos los últimos 5000
                Y = Y(end-4999:end);
            end

            % Actualizamos los datos de la línea de trayectoria.
            estado.trayectoria.XData = X;
            estado.trayectoria.YData = Y;
        end

        % --- Actualizar orientación y posición del triángulo del robot ---
        % Matriz de rotación 2D:
        % [ cos(theta) -sin(theta)
        %   sin(theta)  cos(theta) ]
        R = [cos(estado.anguloYaw) -sin(estado.anguloYaw); ...
             sin(estado.anguloYaw)  cos(estado.anguloYaw)];

        % Multiplicamos la matriz de rotación por las coordenadas base del triángulo.
        % estado.robotBase es una matriz Nx2, trasponemos para multiplicar.
        coordsRot   = (R * estado.robotBase.').';  % (R*[x;y]) para cada punto

        % Sumamos la traslación (posX,posY) para tener coordenadas en el mundo.
        coordsWorld = coordsRot + [estado.posX estado.posY];

        % Actualizamos las coordenadas del patch (triángulo) si sigue válido.
        if isvalid(estado.robotPatch)
            estado.robotPatch.XData = coordsWorld(:,1); % Nueva X de cada vértice
            estado.robotPatch.YData = coordsWorld(:,2); % Nueva Y de cada vértice
        end
    end

    function enviarVelocidad(velIzq, velDer)
        % ------------------------------------------------------
        % Esta función construye un comando de texto de la forma:
        %   "VEL,vIzq,vDer\n"
        % y lo envía por Bluetooth al ESP32.
        % velIzq y velDer son valores de -255 a 255 (PWM).
        % ------------------------------------------------------
        if ~estado.conectado || isempty(estado.puertoSerial)
            % Si no hay conexión Bluetooth, avisamos y salimos.
            agregarLog('No hay Bluetooth conectado. No se envió comando VEL.');
            return;
        end

        % Limitamos las velocidades al rango [-255, 255].
        velIzq = max(min(velIzq, 255), -255);
        velDer = max(min(velDer, 255), -255);

        % Construimos el string con sprintf.
        % %d: número entero.
        % \n: salto de línea (recordemos que el ESP32 lee línea a línea).
        comando = sprintf('VEL,%d,%d\n', round(velIzq), round(velDer));

        try
            % Enviamos el comando por el objeto Bluetooth.
            write(estado.puertoSerial, comando, "char");
            agregarLog(['Enviado (manual): ' strtrim(comando)]);
        catch ME
            agregarLog(['Error al enviar comando: ' ME.message]);
        end
    end

    function actualizarVelBase(nuevaVel)
        % Esta función se llama cuando el usuario cambia el campo "Vel Base"
        % en la GUI. Simplemente actualiza estado.velBase y lo deja registrado.
        estado.velBase = nuevaVel;
        agregarLog(['Velocidad base actualizada a ' num2str(nuevaVel)]);
    end

    function actualizarVelGiro(nuevaVel)
        % Función similar a la anterior, pero para la velocidad de giro.
        estado.velGiro = nuevaVel;
        agregarLog(['Velocidad de giro actualizada a ' num2str(nuevaVel)]);
    end

    function callbackModoRuta(src,~)
        % ------------------------------------------------------
        % Callback del botón "Modo dibujar ruta".
        % - Si no está activo, lo activa y prepara la GUI para captar clics.
        % - Si está activo, lo desactiva y deja de captar clics.
        % src es el propio botón que se ha pulsado.
        % ------------------------------------------------------
        if ~estado.dibujandoRuta
            % Estábamos sin dibujar, ahora ACTIVAMOS modo dibujo.
            estado.dibujandoRuta = true;
            src.Text = 'Terminar dibujo ruta';   % Cambiamos el texto del botón.

            % Reiniciamos la ruta anterior (si había).
            estado.rutaX = [];
            estado.rutaY = [];
            % Si había un gráfico de ruta, lo borramos.
            if ~isempty(estado.rutaPlot) && isvalid(estado.rutaPlot)
                delete(estado.rutaPlot);
            end
            estado.rutaPlot = [];

            % Activamos la función callbackClickRuta para cuando se haga clic en el eje.
            estado.ejesAnim.ButtonDownFcn = @callbackClickRuta; 
            %ButtonDownFcn es, literalmente, “qué función se ejecuta cuando hago clic con el mouse sobre este objeto” en MATLAB.
            agregarLog('Modo dibujo: haga clic en el plano para añadir puntos.');
        else
            % Estábamos dibujando, ahora DESACTIVAMOS modo dibujo.
            estado.dibujandoRuta = false;
            src.Text = 'Modo dibujar ruta';      % Volvemos al texto original del botón.
            estado.ejesAnim.ButtonDownFcn = [];  % Quitamos el callback de clic.
            agregarLog('Dibujo de ruta finalizado.');
        end
    end

    function callbackClickRuta(ax,event)
        % ------------------------------------------------------
        % Esta función se ejecuta cuando se hace clic en el eje (uiaxes),
        % pero solo cuando el modo "dibujandoRuta" está activo.
        %
        % ax    -> es el eje donde se hizo clic (ejesAnim).
        % event -> contiene información sobre el clic, incluyendo la posición
        %          en coordenadas del eje.
        % ------------------------------------------------------
        if ~estado.dibujandoRuta
            % Si ya no estamos en modo dibujo, no hacemos nada.
            return;
        end

        % event.IntersectionPoint tiene (x,y,z) del punto en el plano.
        cp = event.IntersectionPoint;
        x = cp(1);  % Coordenada X del clic
        y = cp(2);  % Coordenada Y del clic

        % Primer punto de la ruta: lo anclamos a la pose actual del robot.
        if isempty(estado.rutaX)
            estado.rutaX(1) = estado.posX;
            estado.rutaY(1) = estado.posY;
        end

        % Añadimos el nuevo punto clicado a la ruta.
        estado.rutaX(end+1) = x; %#ok<AGROW>  % AGROW suprime warning por crecer vector
        estado.rutaY(end+1) = y; %#ok<AGROW>

        % Si todavía no se había creado la línea de ruta, la creamos.
        if isempty(estado.rutaPlot) || ~isvalid(estado.rutaPlot)
            hold(ax,'on');
            estado.rutaPlot = plot(ax, estado.rutaX, estado.rutaY, '--b', ...
                'LineWidth',1.5, ...
                'HitTest','off','PickableParts','none');
            hold(ax,'off');
        else
            % Si ya existe, solo actualizamos sus datos X e Y.
            estado.rutaPlot.XData = estado.rutaX;
            estado.rutaPlot.YData = estado.rutaY;
        end
    end

    %==== ENVÍO RUTA MODO WAYPOINTS ====
    function callbackEnviarRutaWaypoints(~,~)
        % ------------------------------------------------------
        % Esta función se llama cuando se pulsa el botón
        % "Enviar ruta (WAYPOINTS)".
        % Toma la ruta guardada en estado.rutaX/Y y la manda al ESP32
        % como:
        %   PATH_START,N
        %   WP,x1,y1
        %   WP,x2,y2
        %   ...
        %   PATH_GO
        % ------------------------------------------------------
        if ~estado.conectado || isempty(estado.puertoSerial)
            agregarLog('No hay Bluetooth conectado. No se envió ruta (WAYPOINTS).');
            return;
        end

        % Número de puntos de la ruta.
        N = numel(estado.rutaX);
        if N < 2
            agregarLog('Ruta muy corta (mínimo 2 puntos).');
            return;
        end

        try
            % Primero mandamos PATH_START,N
            comando = sprintf('PATH_START,%d\n', N);
            write(estado.puertoSerial, comando, "char");
            pause(0.01);   % Pequeña pausa para no saturar el buffer del ESP32

            % Mandamos cada waypoint con su X e Y.
            for k = 1:N
                comando = sprintf('WP,%.4f,%.4f\n', estado.rutaX(k), estado.rutaY(k));
                write(estado.puertoSerial, comando, "char");
                pause(0.005);   % Pausa corta entre puntos
            end

            % Finalmente PATH_GO indica que terminamos de enviar la ruta.
            write(estado.puertoSerial, "PATH_GO\n", "char");
            agregarLog(['Ruta (WAYPOINTS) enviada al robot con ' num2str(N) ' puntos.']);
        catch ME
            agregarLog(['Error al enviar ruta (WAYPOINTS): ' ME.message]);
        end
    end

    %==== VISUALIZADOR DE PASOS ====
    function generarTrayectoriaInterna()
        % ------------------------------------------------------
        % A partir de la ruta dibujada (estado.rutaX/Y), esta función
        % genera una trayectoria con muchos puntos intermedios, separados
        % un tiempo Ts (estado.Ts). Es decir, hace una "interpolación"
        % suponiendo que el robot se mueve a velocidad lineal constante.
        % ------------------------------------------------------
        if numel(estado.rutaX) < 2
            error('Debe dibujar primero una ruta (mínimo 2 puntos).');
        end

        Ts = estado.Ts;          % Tiempo de muestreo que se usará
        xRuta = estado.rutaX(:); % Aseguramos forma de columna
        yRuta = estado.rutaY(:);

        vDeseada = 0.05;   % Velocidad lineal deseada (m/s)

        trayX = [];
        trayY = [];

        % Recorremos cada segmento [punto i -> punto i+1].
        for i = 1:(numel(xRuta)-1)
            x1 = xRuta(i);   y1 = yRuta(i);
            x2 = xRuta(i+1); y2 = yRuta(i+1);

            dx = x2 - x1;              % Diferencia en X
            dy = y2 - y1;              % Diferencia en Y
            L  = hypot(dx,dy);         % Longitud del segmento (distancia)
            if L == 0, continue; end   % Si dos puntos son idénticos, saltamos

            t_seg = L / vDeseada;                   % Tiempo que tardaríamos a esa velocidad
            n_seg = max(1, ceil(t_seg / Ts));       % Número de muestras en ese segmento

            % Generamos puntos intermedios con interpolación lineal.
            for k = 0:(n_seg-1)
                s = k / n_seg;                      % s va de 0 a (n_seg-1)/n_seg
                %s es un parámetro adimensional (sin unidades) que representa el “porcentaje de avance” a lo largo
                % del segmento entre dos puntos de la ruta.
                trayX(end+1,1) = x1 + s*dx; %#ok<AGROW>
                trayY(end+1,1) = y1 + s*dy; %#ok<AGROW>
            end
        end

        % Aseguramos que el último punto de la trayectoria coincide
        % EXACTAMENTE con el último punto de la ruta dibujada.
        trayX(end+1,1) = xRuta(end);
        trayY(end+1,1) = yRuta(end);

        % Guardamos la trayectoria generada en el estado.
        estado.trayX_k   = trayX;
        estado.trayY_k   = trayY;
        estado.Nmuestras = numel(trayX);

        % Actualizamos en la GUI el campo "N gen".
        estado.campoNmuestras.Value = estado.Nmuestras;

        agregarLog(sprintf('Trayectoria (visualizador de pasos) generada: Ts=%.4f s, N=%d.', ...
            Ts, estado.Nmuestras));
    end

    function callbackEnviarTrayectoriaBloques(~,~)
        % ------------------------------------------------------
        % Esta función:
        % 1) Genera la trayectoria interna (muchos puntos).
        % 2) Envía al ESP32 el comando CMD:SET_TS con el Ts.
        % 3) Envía la trayectoria en bloques CMD:TRAY_BLOQUE con:
        %    OFFSET, COUNT, X=..., Y=..., END.
        % ------------------------------------------------------
        if ~estado.conectado || isempty(estado.puertoSerial)
            agregarLog('No hay Bluetooth conectado. No se envió trayectoria (CMD:TRAY_BLOQUE).');
            return;
        end

        % Generamos primero la trayectoria interna.
        try
            generarTrayectoriaInterna();
        catch ME
            agregarLog(['Error al generar trayectoria: ' ME.message]);
            return;
        end

        Ts        = estado.Ts;
        xk        = estado.trayX_k;
        yk        = estado.trayY_k;
        N         = numel(xk);          % Número total de muestras
        blockSize = estado.blockSize;   % Tamaño de bloque

        if N < 2
            agregarLog('Trayectoria generada con menos de 2 muestras. No se envía.');
            return;
        end

        try
            % Paso 1: Enviar configuración de Ts al ESP32.
            write(estado.puertoSerial, "CMD:SET_TS\n", "char");
            cmdTs = sprintf('TS=%.6f\n', Ts);
            write(estado.puertoSerial, cmdTs, "char");
            write(estado.puertoSerial, "END\n", "char");
            pause(0.01);

            % Paso 2: Enviar la trayectoria en bloques.
            offset = 0;      % Índice de inicio del bloque
            while offset < N
                % Cantidad de puntos en este bloque (no exceder blockSize ni N)
                count = min(blockSize, N - offset);

                % Indicar inicio de bloque de trayectoria
                write(estado.puertoSerial, "CMD:TRAY_BLOQUE\n", "char");

                % Enviar OFFSET
                cmdOffset = sprintf('OFFSET=%d\n', offset);
                write(estado.puertoSerial, cmdOffset, "char");

                % Enviar COUNT
                cmdCount = sprintf('COUNT=%d\n', count);
                write(estado.puertoSerial, cmdCount, "char");

                % Extraermos las muestras X e Y de este bloque.
                xs = xk(offset+1:offset+count).';
                ys = yk(offset+1:offset+count).';

                % Convertimos cada valor a string con 4 decimales.
                % sprintfc devuelve un cell array de strings, uno por elemento.
                strX = join(string(sprintfc('%.4f', num2cell(xs))), ",");
                strY = join(string(sprintfc('%.4f', num2cell(ys))), ",");

                % Construimos las líneas "X=..." y "Y=..."
                lineaX = "X=" + strX + "\n";
                lineaY = "Y=" + strY + "\n";

                % Enviamos X, Y y END para cerrar este bloque.
                write(estado.puertoSerial, char(lineaX), "char");
                write(estado.puertoSerial, char(lineaY), "char");
                write(estado.puertoSerial, "END\n", "char");

                % Avanzamos el offset al siguiente bloque.
                offset = offset + count;
                pause(0.01);  % Evitamos saturar el buffer del ESP32
            end

            agregarLog(sprintf('Trayectoria enviada en bloques. N=%d, COUNT=%d.', ...
                N, blockSize));
        catch ME
            agregarLog(['Error al enviar trayectoria (CMD:TRAY_BLOQUE): ' ME.message]);
        end
    end

    function enviarComandoSimple(nombre)
        % ------------------------------------------------------
        % Envía un comando simple al ESP32 de la forma:
        %   CMD:NOMBRE\n
        % Ejemplo: START, STOP, HOME...
        % ------------------------------------------------------
        if ~estado.conectado || isempty(estado.puertoSerial)
            agregarLog(['No hay Bluetooth conectado. No se envió CMD:' nombre '.']);
            return;
        end

        % upper(nombre): pone en mayúsculas el nombre.
        cmd = sprintf('CMD:%s\n', upper(nombre));
        try
            write(estado.puertoSerial, cmd, "char");
            agregarLog(['Enviado ' strtrim(cmd)]);
        catch ME
            agregarLog(['Error al enviar comando ' strtrim(cmd) ': ' ME.message]);
        end
    end

    function agregarLog(texto)
        % ------------------------------------------------------
        % Añade la cadena "texto" como una nueva línea al área de log.
        % - Mantiene un máximo de 120 líneas para no crecer infinito.
        % ------------------------------------------------------
        if isvalid(estado.areaLog)
            v = estado.areaLog.Value;  % Obtenemos el contenido actual
            % Value puede ser char, string o cellstr.
            if ischar(v) || isstring(v)
                v = cellstr(v);
            end
            % Añadimos la nueva línea al final.
            v{end+1} = char(texto);
            % Si hay más de 120 líneas, recortamos las más antiguas.
            if numel(v) > 120
                v = v(end-119:end);
            end
            % Guardamos de nuevo en el área de texto.
            estado.areaLog.Value = v;
        end
    end

end
