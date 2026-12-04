function control_robot_esp32_mpu6050_serial
% GUI_Robot_MPU6050
% por qué: agrupar en una sola función toda la interfaz gráfica para controlar el robot.
% para qué: permitir ejecutar la GUI simplemente llamando GUI_Robot_MPU6050 desde MATLAB.

    %===========================
    % 1) ESTADO COMPARTIDO
    %===========================
    % por qué: necesitamos una estructura que contenga todas las variables
    %          que comparten la GUI y los callbacks.
    % para qué: facilitar que los diferentes botones y callbacks accedan y
    %           modifiquen los mismos datos (puerto serie, velocidades, etc.).
    estado.puertoSerial   = [];   % por qué: al inicio no hay puerto abierto.
                                  % para qué: aquí se guardará el objeto serialport.
    estado.conectado      = false;% por qué: bandera de conexión.
                                  % para qué: saber si ya podemos enviar/recibir datos.

    % Velocidades lógicas (PWM) para los comandos FWD/BWD/LEFT/RIGHT
    estado.velBase        = 180;  % por qué: valor de PWM típico para avanzar/retroceder.
                                  % para qué: usarlo como referencia en los botones FWD/BWD.
    estado.velGiro        = 160;  % por qué: algo menor para giros suaves.
                                  % para qué: usarlo en los comandos LEFT/RIGHT.

    % Velocidades actualmente enviadas a los motores
    estado.velActualIzq   = 0;    % por qué: almacenar la última orden enviada a motor izquierdo.
                                  % para qué: usarla en la animación para estimar velocidad lineal.
    estado.velActualDer   = 0;    % por qué: almacenar la última orden enviada a motor derecho.
                                  % para qué: lo mismo para el motor derecho.

    % Estado cinemático del robot para animación
    estado.posX           = 0;    % por qué: coordenada X de la posición del robot en el plano.
                                  % para qué: dibujar dónde está en la animación.
    estado.posY           = 0;    % por qué: coordenada Y de la posición del robot.
                                  % para qué: actualizar la trayectoria.
    estado.anguloYaw      = 0;    % por qué: orientación del robot (rad).
                                  % para qué: saber hacia dónde apunta para avanzar en esa dirección.
    estado.tUltimoIMU     = [];   % por qué: timestamp de la última lectura IMU.
                                  % para qué: calcular dt entre muestras y hacer integración.

    % Factor de conversión de PWM a velocidad "gráfica"
    estado.factorVelLineal = 0.003; % por qué: escala empírica.
                                    % para qué: ajustar la rapidez de la animación en pantalla.

    % Geometría del robot como un triángulo en coordenadas locales
    estado.robotBase = [ ...
         0.15   0.00;   % por qué: vértice frontal del robot.
                         % para qué: indicar dirección de avance.
        -0.15  -0.10;   % por qué: esquina trasera izquierda.
        -0.15   0.10];  % por qué: esquina trasera derecha.

    % Manejadores gráficos que se llenarán luego
    estado.robotPatch  = [];      % por qué: guardará el patch (triángulo del robot).
    estado.trayectoria = [];      % por qué: guardará la línea de trayectoria.
    estado.ejesAnim    = [];      % por qué: guardará los ejes de la animación.
    estado.areaLog     = [];      % por qué: guardará el text area del log.

    %===========================
    % 2) VENTANA PRINCIPAL
    %===========================
    % por qué: uifigure crea la ventana principal de la app.
    % para qué: contenedor de todos los paneles y controles.
    ventana = uifigure( ...
        'Name','Control Robot MPU6050 - ESP32', ...  % título de la ventana
        'Position',[100 100 900 450]);               % posición y tamaño [x y ancho alto]

    % por qué: uigridlayout divide la ventana en filas y columnas.
    % para qué: organizar los paneles de forma responsiva.
    gl = uigridlayout(ventana,[2 3]);
    gl.RowHeight   = {'1x','2x'};      % por qué: primera fila 1x, segunda 2x (más alta).
    gl.ColumnWidth = {'1x','1x','1x'}; % para qué: tres columnas del mismo ancho.

    %===========================
    % 3) PANEL CONEXIÓN
    %===========================
    % por qué: panel para todo lo referente a la conexión serial.
    % para qué: agrupar campos de COM, baudios y botones de conectar/desconectar.
    panelConexion = uipanel(gl, ...
        'Title','Conexión Serial', ...
        'FontWeight','bold');
    panelConexion.Layout.Row    = 1; % por qué: fila 1.
    panelConexion.Layout.Column = 1; % para qué: columna 1.

    % por qué: grid interno con 3 filas y 2 columnas dentro del panel.
    % para qué: ordenar etiquetas, campos y botones.
    glCon = uigridlayout(panelConexion,[3 2]);
    glCon.RowHeight   = {30,30,30};
    glCon.ColumnWidth = {'1x','1x'};

    % Etiqueta de puerto COM
    uilabel(glCon,'Text','Puerto COM:');  % por qué: explicar qué se ingresa en el campo.
                                          % para qué: guiar al usuario.

    % Campo de texto para el puerto COM
    campoPuerto = uieditfield(glCon,'text', ...
        'Value','COM5');                  % por qué: valor por defecto.
                                          % para qué: punto de partida para el usuario.

    % Etiqueta de baudrate
    uilabel(glCon,'Text','Baudrate:');    % por qué: mostrar qué valor representa el campo siguiente.
                                          % para qué: evitar ambigüedad.

    % Campo numérico para baudrate
    campoBaudios = uieditfield(glCon,'numeric', ...
        'Value',115200);                  % por qué: velocidad habitual para ESP32.
                                          % para qué: asegurar coincidencia con Serial.begin().

    % Botón CONECTAR
    botonConectar = uibutton(glCon,'Text','Conectar', ...
        'ButtonPushedFcn',@callbackConectar);  % por qué: callback cuando se presiona.
                                               % para qué: ejecutar conexión serie.
    botonConectar.Layout.Row    = 3;    % por qué: lo ubicamos en la tercera fila.
    botonConectar.Layout.Column = 1;    % para qué: primera columna.

    % Botón DESCONECTAR
    botonDesconectar = uibutton(glCon,'Text','Desconectar', ...
        'Enable','off', ...              % por qué: inicialmente está deshabilitado.
        'ButtonPushedFcn',@callbackDesconectar); % para qué: se activará cuando haya conexión.
    botonDesconectar.Layout.Row    = 3;
    botonDesconectar.Layout.Column = 2;

    %===========================
    % 4) PANEL DATOS MPU6050
    %===========================
    panelDatos = uipanel(gl, ...
        'Title','Datos MPU6050 (filtrados)', ...
        'FontWeight','bold');
    panelDatos.Layout.Row    = 1;    % por qué: parte superior.
    panelDatos.Layout.Column = [2 3];% para qué: ocupa columnas 2 y 3.

    % Grid interno para organizar etiquetas y campos numéricos
    glDatos = uigridlayout(panelDatos,[4 4]);
    glDatos.RowHeight   = {30,30,30,30};
    glDatos.ColumnWidth = {80,'1x',80,'1x'};

    %--------- Aceleraciones ---------
    uilabel(glDatos,'Text','ax (g):');   % por qué: etiqueta para acel X.
    campo_ax = uieditfield(glDatos,'numeric','Editable','off','Value',0);
    % para qué: mostrar ax en unidades de g.

    uilabel(glDatos,'Text','ay (g):');   % idem para Y.
    campo_ay = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    uilabel(glDatos,'Text','az (g):');   % idem para Z.
    campo_az = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    %--------- Giroscopio ---------
    uilabel(glDatos,'Text','gx (°/s):'); % por qué: velocidad angular eje X.
    campo_gx = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    uilabel(glDatos,'Text','gy (°/s):'); % idem eje Y.
    campo_gy = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    uilabel(glDatos,'Text','gz (°/s):'); % idem eje Z (yaw).
    campo_gz = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    %--------- Temperatura ---------
    uilabel(glDatos,'Text','Temp (°C):'); % por qué: monitorizar temp interna del chip.
    campo_temp = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    % Guardamos referencias a estos campos en el estado
    estado.campo_ax   = campo_ax;   % por qué: los callbacks los actualizarán.
    estado.campo_ay   = campo_ay;
    estado.campo_az   = campo_az;
    estado.campo_gx   = campo_gx;
    estado.campo_gy   = campo_gy;
    estado.campo_gz   = campo_gz;
    estado.campo_temp = campo_temp;

    %===========================
    % 5) PANEL CONTROL MOTORES
    %===========================
    panelControl = uipanel(gl, ...
        'Title','Control Robot - L298N', ...
        'FontWeight','bold');
    panelControl.Layout.Row    = 2; % por qué: parte inferior.
    panelControl.Layout.Column = 1; % para qué: columna izquierda.

    glCtrl = uigridlayout(panelControl,[3 3]);
    glCtrl.RowHeight   = {40,40,40};
    glCtrl.ColumnWidth = {'1x','1x','1x'};

    % Botón FWD (adelante)
    botonFWD = uibutton(glCtrl,'Text','FWD', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( estado.velBase, estado.velBase ));
    % por qué: el callback anónimo llama enviarVelocidad con vel igual en ambos motores.
    % para qué: hacer que el robot avance recto.
    botonFWD.Layout.Row    = 1;
    botonFWD.Layout.Column = 2;

    % Botón LEFT (giro izquierda)
    botonLEFT = uibutton(glCtrl,'Text','LEFT', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( -estado.velGiro, estado.velGiro ));
    % por qué: motor izq hacia atrás, der hacia adelante.
    % para qué: giro sobre su eje hacia la izquierda.
    botonLEFT.Layout.Row    = 2;
    botonLEFT.Layout.Column = 1;

    % Botón STOP
    botonSTOP = uibutton(glCtrl,'Text','STOP', ...
        'FontWeight','bold', ...
        'BackgroundColor',[1 0.5 0.5], ... % por qué: color resaltado.
        'ButtonPushedFcn',@(~,~) enviarVelocidad( 0, 0 ));
    % para qué: detener ambos motores.
    botonSTOP.Layout.Row    = 2;
    botonSTOP.Layout.Column = 2;

    % Botón RIGHT (giro derecha)
    botonRIGHT = uibutton(glCtrl,'Text','RIGHT', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( estado.velGiro, -estado.velGiro ));
    % por qué: motor izq adelante, der atrás.
    % para qué: giro sobre su eje hacia la derecha.
    botonRIGHT.Layout.Row    = 2;
    botonRIGHT.Layout.Column = 3;

    % Botón BWD (atrás)
    botonBWD = uibutton(glCtrl,'Text','BWD', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( -estado.velBase, -estado.velBase ));
    % por qué: mismas velocidades negativas.
    % para qué: retroceder recto.
    botonBWD.Layout.Row    = 3;
    botonBWD.Layout.Column = 2;

    % Campo Vel Base
    uilabel(glCtrl,'Text','Vel Base:','HorizontalAlignment','right');
    campoVelBase = uieditfield(glCtrl,'numeric', ...
        'Value',estado.velBase, ...
        'ValueChangedFcn',@(src,~) actualizarVelBase(src.Value));
    % por qué: modificar el valor base desde la GUI.
    % para qué: ajustar qué tan rápido avanza el robot.
    campoVelBase.Layout.Row    = 3;
    campoVelBase.Layout.Column = 1;

    % Campo Vel Giro
    uilabel(glCtrl,'Text','Vel Giro:','HorizontalAlignment','right');
    campoVelGiro = uieditfield(glCtrl,'numeric', ...
        'Value',estado.velGiro, ...
        'ValueChangedFcn',@(src,~) actualizarVelGiro(src.Value));
    % por qué: modificar el valor de giro desde la GUI.
    % para qué: controlar la rapidez de giro del robot.
    campoVelGiro.Layout.Row    = 3;
    campoVelGiro.Layout.Column = 3;

    %===========================
    % 6) PANEL ANIMACIÓN
    %===========================
    panelAnim = uipanel(gl, ...
        'Title','Animación Robot (vista superior)', ...
        'FontWeight','bold');
    panelAnim.Layout.Row    = 2;
    panelAnim.Layout.Column = 2;

    % por qué: uiaxes crea un área de gráficos dentro del panel.
    % para qué: dibujar robot y trayectoria.
    ejesAnim = uiaxes(panelAnim, ...
        'Position',[20 20 260 180]);
    title(ejesAnim,'Trayectoria');
    xlabel(ejesAnim,'X (u)');
    ylabel(ejesAnim,'Y (u)');
    axis(ejesAnim,[-1 1 -1 1]);  % por qué: límites iniciales del área visible.
    axis(ejesAnim,'equal');      % para qué: mismas escalas en x y y.
    grid(ejesAnim,'on');         % por qué: cuadrícula de referencia visual.
    hold(ejesAnim,'on');         % para qué: permitir varios gráficos superpuestos.

    % Inicializamos la trayectoria con el punto (0,0)
    estado.trayectoria = plot(ejesAnim, estado.posX, estado.posY, 'LineWidth',1);

    % Calculamos la posición inicial del triángulo en el mundo
    coordsIniciales = estado.robotBase + [estado.posX estado.posY];
    estado.robotPatch = patch(ejesAnim, ...
        coordsIniciales(:,1), coordsIniciales(:,2), ...
        [0.2 0.8 0.2]);  % por qué: color verde.
                         % para qué: representar el cuerpo del robot.
    hold(ejesAnim,'off');
    estado.ejesAnim = ejesAnim;

    %===========================
    % 7) PANEL LOG / DEBUG
    %===========================
    panelLog = uipanel(gl, ...
        'Title','Registro / Debug', ...
        'FontWeight','bold');
    panelLog.Layout.Row    = 2;
    panelLog.Layout.Column = 3;

    glLog = uigridlayout(panelLog,[1 1]);
    areaLog = uitextarea(glLog, ...
        'Editable','off', ...
        'Value',{'Esperando conexión...'});
    % por qué: mostrar mensajes de eventos, errores, etc.
    % para qué: facilitar la depuración con estudiantes.
    estado.areaLog = areaLog;

    % Guardamos el estado en la figura (opcional)
    ventana.UserData = estado;

    %===========================
    % CALLBACKS
    %===========================

    function callbackConectar(~,~)
        % por qué: se ejecuta cuando se pulsa el botón "Conectar".
        % para qué: abrir el puerto serie y configurar el callback de lectura.

        if estado.conectado
            agregarLog('Ya hay una conexión activa.');
            return;
        end

        puerto  = strtrim(campoPuerto.Value);  % por qué: leer el nombre del puerto.
                                               % para qué: conectar en ese COM.
        baudios = campoBaudios.Value;          % por qué: leer baudrate de la GUI.

        try
            ps = serialport(puerto, baudios);  % por qué: crear objeto de puerto serie.
                                               % para qué: establecer comunicación con ESP32.
            configureTerminator(ps,'LF');      % por qué: ESP32 termina líneas con '\n'.
                                               % para qué: que readline sepa dónde cortar.

            % Registrar callback cuando llegue una línea completa
            configureCallback(ps,'terminator',@callbackLecturaSerial);

            estado.puertoSerial = ps;
            estado.conectado    = true;

            botonConectar.Enable    = 'off';   % por qué: ya no se puede reconectar.
            botonDesconectar.Enable = 'on';    % para qué: ahora sí se puede desconectar.

            agregarLog(['Conectado a ' puerto ' a ' num2str(baudios) ' baudios.']);
        catch ME
            agregarLog(['Error al conectar: ' ME.message]);
            estado.puertoSerial = [];
            estado.conectado    = false;
        end
    end

    function callbackDesconectar(~,~)
        % por qué: se ejecuta al pulsar "Desconectar".
        % para qué: cerrar el puerto y desactivar callbacks.

        if ~estado.conectado || isempty(estado.puertoSerial)
            agregarLog('No hay conexión activa.');
            return;
        end

        try
            configureCallback(estado.puertoSerial,'off'); % por qué: desactivar callback.
            clear estado.puertoSerial;                    % para qué: liberar el objeto serialport.
        catch ME
            agregarLog(['Error al desconectar: ' ME.message]);
        end

        estado.puertoSerial = [];
        estado.conectado    = false;

        botonConectar.Enable    = 'on';
        botonDesconectar.Enable = 'off';

        agregarLog('Puerto desconectado.');
    end

    function callbackLecturaSerial(src,~)
        % por qué: se ejecuta automáticamente cada vez que llega una línea del ESP32.
        % para qué: parsear los datos del MPU6050 y actualizar GUI + animación.

        try
            linea = strtrim(readline(src));   % por qué: leer una línea completa.
                                              % para qué: obtener la cadena CSV.
            if isempty(linea)
                return;
            end

            partes = split(linea, ',');       % por qué: separar por comas.
                                              % para qué: extraer cada valor numérico.
            if numel(partes) ~= 6
                agregarLog(['Línea ignorada: ' char(linea)]);
                return;
            end

            valores = str2double(partes);     % por qué: convertir a double.
                                              % para qué: operar matemáticamente con ellos.
            if any(isnan(valores))
                agregarLog(['Línea con NaN: ' char(linea)]);
                return;
            end

            ax_g   = valores(1);
            ay_g   = valores(2);
            az_g   = valores(3);
            gx_dps = valores(4);
            gy_dps = valores(5);
            gz_dps = valores(6);  % giro alrededor del eje Z (yaw).

            % Actualizar campos numéricos de la GUI
            estado.campo_ax.Value   = ax_g;
            estado.campo_ay.Value   = ay_g;
            estado.campo_az.Value   = az_g;
            estado.campo_gx.Value   = gx_dps;
            estado.campo_gy.Value   = gy_dps;
            estado.campo_gz.Value   = gz_dps;

            % Actualizar animación del robot usando gz_dps y velocidades actuales
            actualizarAnimacionRobot(gz_dps);

        catch ME
            agregarLog(['Error en callbackLecturaSerial: ' ME.message]);
        end
    end

    function actualizarAnimacionRobot(gz_dps)
        % por qué: actualizar la pose (x,y,yaw) del robot en función de:
        %          - yaw rate medido por la IMU (gz_dps).
        %          - velocidad lineal aproximada (a partir de PWM enviado).
        % para qué: mostrar en pantalla un "robot" moviéndose y girando.

        tAhora = now;   % por qué: tiempo actual en días.
                        % para qué: usaremos diferencia con la muestra previa.

        if isempty(estado.tUltimoIMU)
            estado.tUltimoIMU = tAhora; % por qué: primera muestra, solo inicializamos.
            return;
        end

        % dt en segundos: diferencia de días * 24h * 3600s
        dt = (tAhora - estado.tUltimoIMU) * 24 * 3600;
        estado.tUltimoIMU = tAhora;

        if dt <= 0 || dt > 1
            % por qué: si dt es negativo o demasiado grande, ignoramos para evitar saltos.
            return;
        end

        % Velocidad lineal aproximada desde PWM
        v_lineal = estado.factorVelLineal * (estado.velActualIzq + estado.velActualDer)/2;
        % por qué: usamos el promedio de ambas ruedas.
        % para qué: aproximar la velocidad de avance del robot.

        % Velocidad angular yaw desde gz (°/s → rad/s)
        w_yaw = gz_dps * pi/180;

        % Actualizar orientación
        estado.anguloYaw = estado.anguloYaw + w_yaw * dt;

        % Normalizar yaw en [-pi, pi]
        if estado.anguloYaw > pi
            estado.anguloYaw = estado.anguloYaw - 2*pi;
        elseif estado.anguloYaw < -pi
            estado.anguloYaw = estado.anguloYaw + 2*pi;
        end

        % Actualizar posición X, Y según v_lineal y yaw
        estado.posX = estado.posX + v_lineal * dt * cos(estado.anguloYaw);
        estado.posY = estado.posY + v_lineal * dt * sin(estado.anguloYaw);

        % Matriz de rotación 2D
        R = [cos(estado.anguloYaw) -sin(estado.anguloYaw); ...
             sin(estado.anguloYaw)  cos(estado.anguloYaw)];
        % por qué: rotar las coordenadas locales del robot.
        % para qué: orientarlo en la dirección actual.

        coordsRot   = (R * estado.robotBase.').';     % por qué: aplicar rotación a cada vértice.
        coordsWorld = coordsRot + [estado.posX estado.posY]; % para qué: trasladar al punto (posX,posY).

        % Actualizar la forma del robot en la figura
        if isvalid(estado.robotPatch)
            estado.robotPatch.XData = coordsWorld(:,1);
            estado.robotPatch.YData = coordsWorld(:,2);
        end

        % Actualizar la trayectoria
        if isvalid(estado.trayectoria)
            X = estado.trayectoria.XData;
            Y = estado.trayectoria.YData;
            X(end+1) = estado.posX;
            Y(end+1) = estado.posY;

            % Limitar longitud del vector para que no crezca infinito
            if numel(X) > 500
                X = X(end-499:end);
                Y = Y(end-499:end);
            end

            estado.trayectoria.XData = X;
            estado.trayectoria.YData = Y;
        end

        % Ajustar los límites del eje alrededor del robot
        margen = 0.5;
        xlim(estado.ejesAnim,[estado.posX - margen, estado.posX + margen]);
        ylim(estado.ejesAnim,[estado.posY - margen, estado.posY + margen]);
    end

    function enviarVelocidad(velIzq, velDer)
        % por qué: empaquetar el comando "VEL,vIzq,vDer" a ESP32.
        % para qué: reutilizar esta lógica en todos los botones de movimiento.

        if ~estado.conectado || isempty(estado.puertoSerial)
            agregarLog('No hay puerto conectado. No se envió comando.');
            return;
        end

        % Saturar al rango [-255, 255]
        velIzq = max(min(velIzq, 255), -255);
        velDer = max(min(velDer, 255), -255);

        % Guardar las velocidades para la animación
        estado.velActualIzq = velIzq;
        estado.velActualDer = velDer;

        % Construir el comando de texto
        comando = sprintf('VEL,%d,%d\n', round(velIzq), round(velDer));

        try
            write(estado.puertoSerial, comando, 'string');  % por qué: enviar string al ESP32.
            agregarLog(['Enviado: ' comando]);              % para qué: registrar qué se envió.
        catch ME
            agregarLog(['Error al enviar comando: ' ME.message]);
        end
    end

    function actualizarVelBase(nuevaVel)
        % por qué: se ejecuta cuando el usuario cambia el campo Vel Base.
        % para qué: actualizar el parámetro global de velocidad base.
        estado.velBase = nuevaVel;
        agregarLog(['Velocidad base actualizada a ' num2str(nuevaVel)]);
    end

    function actualizarVelGiro(nuevaVel)
        % por qué: se ejecuta cuando el usuario cambia el campo Vel Giro.
        % para qué: actualizar el parámetro de velocidad de giro.
        estado.velGiro = nuevaVel;
        agregarLog(['Velocidad de giro actualizada a ' num2str(nuevaVel)]);
    end

    function agregarLog(texto)
        % por qué: centralizar la escritura en el cuadro de log.
        % para qué: mostrar un historial de mensajes de forma ordenada.

        if isvalid(estado.areaLog)
            v = estado.areaLog.Value;
            if ischar(v) || isstring(v)
                v = cellstr(v);
            end
            v{end+1} = char(texto);       % añadimos el nuevo mensaje al final.

            if numel(v) > 80             % por qué: limitar a 80 líneas.
                v = v(end-79:end);       % para qué: evitar que el log crezca indefinidamente.
            end
            estado.areaLog.Value = v;
        end
    end

end
