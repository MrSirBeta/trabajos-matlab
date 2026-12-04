function control_robot_esp32_mpu6050_bluetooth_v2
% GUI_Robot_MPU6050
% Interfaz gráfica para:
% - Conectarse automáticamente al ESP32 por Bluetooth ("RobotMPU6050", canal 1).
% - Mostrar datos del MPU6050 en tiempo real.
% - Dibujar una ruta a mano sobre el plano.
% - Enviar esa ruta al ESP32 como WAYPOINTS (modo original).
% - Enviar una trayectoria muestra a muestra en bloques CMD:TRAY_BLOQUE
%   (Visualizador de pasos, generación automática).
% - Visualizar trayectoria real del robot y compararla con la ruta deseada.
% Si hay problema, en el Command Window ejecutar bt = bluetooth("RobotMPU6050", 1);
    %===========================
    % 0) CONFIG BLUETOOTH
    %===========================
    NOMBRE_BT = "RobotMPU6050";  % Debe coincidir con SerialBT.begin("RobotMPU6050");
    CANAL_BT  = 1;               % Según bluetoothlist
    %===========================
    % 1) ESTADO COMPARTIDO
    %===========================
    estado.puertoSerial   = [];
    estado.conectado      = false;

    % Velocidades lógicas (PWM) para control manual
    estado.velBase        = 180;
    estado.velGiro        = 160;

    % Pose del robot (se actualiza desde lo que manda el ESP32)
    estado.posX           = 0;
    estado.posY           = 0;
    estado.anguloYaw      = 0;

    % Ruta dibujada por el usuario (modo "waypoints")
    estado.rutaX          = [];
    estado.rutaY          = [];
    estado.rutaPlot       = [];
    estado.dibujandoRuta  = false;

    % Trayectoria muestra a muestra (Visualizador de pasos, automático)
    estado.Ts             = 0.005;     % tiempo de muestreo fijo (s)
    estado.trayX_k        = [];
    estado.trayY_k        = [];
    estado.Nmuestras      = 0;
    estado.blockSize      = 200;       % COUNT fijo por bloque CMD:TRAY_BLOQUE

    % Manejadores gráficos
    estado.robotPatch     = [];
    estado.trayectoria    = [];
    estado.ejesAnim       = [];
    estado.areaLog        = [];

    %===========================
    % 2) VENTANA PRINCIPAL
    %===========================
    ventana = uifigure( ...
        'Name','Control Robot MPU6050 - ESP32 (Bluetooth directo)', ...
        'Position',[100 100 1100 600]);

    gl = uigridlayout(ventana,[2 3]);
    gl.RowHeight   = {'1x','2x'};
    gl.ColumnWidth = {'1x','1x','1x'};

    %===========================
    % 3) PANEL DATOS MPU6050 (fila 1, columnas 1-3)
    %===========================
    panelDatos = uipanel(gl, ...
        'Title','Datos MPU6050 (filtrados)', ...
        'FontWeight','bold');
    panelDatos.Layout.Row    = 1;
    panelDatos.Layout.Column = [1 3];

    glDatos = uigridlayout(panelDatos,[4 4]);
    glDatos.RowHeight   = {30,30,30,30};
    glDatos.ColumnWidth = {80,'1x',80,'1x'};

    % Aceleraciones
    uilabel(glDatos,'Text','ax (g):');
    campo_ax = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    uilabel(glDatos,'Text','ay (g):');
    campo_ay = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    uilabel(glDatos,'Text','az (g):');
    campo_az = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    % Giroscopio
    uilabel(glDatos,'Text','gx (°/s):');
    campo_gx = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    uilabel(glDatos,'Text','gy (°/s):');
    campo_gy = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    uilabel(glDatos,'Text','gz (°/s):');
    campo_gz = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    % Temperatura
    uilabel(glDatos,'Text','Temp (°C):');
    campo_temp = uieditfield(glDatos,'numeric','Editable','off','Value',0);

    estado.campo_ax   = campo_ax;
    estado.campo_ay   = campo_ay;
    estado.campo_az   = campo_az;
    estado.campo_gx   = campo_gx;
    estado.campo_gy   = campo_gy;
    estado.campo_gz   = campo_gz;
    estado.campo_temp = campo_temp;

    %===========================
    % 4) PANEL CONTROL MANUAL (fila 2, col 1)
    %===========================
    panelControl = uipanel(gl, ...
        'Title','Control Manual Robot', ...
        'FontWeight','bold');
    panelControl.Layout.Row    = 2;
    panelControl.Layout.Column = 1;

    glCtrl = uigridlayout(panelControl,[4 3]);
    glCtrl.RowHeight   = {40,40,40,40};
    glCtrl.ColumnWidth = {'1x','1x','1x'};

    botonFWD = uibutton(glCtrl,'Text','FWD', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( estado.velBase, estado.velBase ));
    botonFWD.Layout.Row    = 1;
    botonFWD.Layout.Column = 2;

    botonLEFT = uibutton(glCtrl,'Text','LEFT', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( -estado.velGiro, estado.velGiro ));
    botonLEFT.Layout.Row    = 2;
    botonLEFT.Layout.Column = 1;

    botonSTOP = uibutton(glCtrl,'Text','STOP', ...
        'FontWeight','bold', ...
        'BackgroundColor',[1 0.5 0.5], ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( 0, 0 ));
    botonSTOP.Layout.Row    = 2;
    botonSTOP.Layout.Column = 2;

    botonRIGHT = uibutton(glCtrl,'Text','RIGHT', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( estado.velGiro, -estado.velGiro ));
    botonRIGHT.Layout.Row    = 2;
    botonRIGHT.Layout.Column = 3;

    botonBWD = uibutton(glCtrl,'Text','BWD', ...
        'FontWeight','bold', ...
        'ButtonPushedFcn',@(~,~) enviarVelocidad( -estado.velBase, -estado.velBase ));
    botonBWD.Layout.Row    = 3;
    botonBWD.Layout.Column = 2;

    uilabel(glCtrl,'Text','Vel Base:','HorizontalAlignment','right');
    campoVelBase = uieditfield(glCtrl,'numeric', ...
        'Value',estado.velBase, ...
        'ValueChangedFcn',@(src,~) actualizarVelBase(src.Value));
    campoVelBase.Layout.Row    = 3;
    campoVelBase.Layout.Column = 1;

    uilabel(glCtrl,'Text','Vel Giro:','HorizontalAlignment','right');
    campoVelGiro = uieditfield(glCtrl,'numeric', ...
        'Value',estado.velGiro, ...
        'ValueChangedFcn',@(src,~) actualizarVelGiro(src.Value));
    campoVelGiro.Layout.Row    = 3;
    campoVelGiro.Layout.Column = 3;

    % Botón para detener motores y ruta
    botonStopRuta = uibutton(glCtrl,'Text','STOP ROUTE', ...
        'FontWeight','bold', ...
        'BackgroundColor',[1 0.7 0.7], ...
        'ButtonPushedFcn',@(~,~) enviarComandoSimple('STOP'));
    botonStopRuta.Layout.Row    = 4;
    botonStopRuta.Layout.Column = [1 3];

    %===========================
    % 5) PANEL ANIMACIÓN + RUTA (fila 2, col 2)
    %===========================
    panelAnim = uipanel(gl, ...
        'Title','Plano (ruta deseada y trayectoria real)', ...
        'FontWeight','bold');
    panelAnim.Layout.Row    = 2;
    panelAnim.Layout.Column = 2;

    glAnim = uigridlayout(panelAnim,[2 1]);
    glAnim.RowHeight = {'4x','fit'};

    ejesAnim = uiaxes(glAnim);
    title(ejesAnim,'Plano X-Y');
    xlabel(ejesAnim,'X (m)');
    ylabel(ejesAnim,'Y (m)');
    axis(ejesAnim,[-0.5 0.5 -0.5 0.5]);
    axis(ejesAnim,'equal');
    grid(ejesAnim,'on');
    hold(ejesAnim,'on');

    estado.trayectoria = plot(ejesAnim, estado.posX, estado.posY, ...
        'LineWidth',1,'HitTest','off','PickableParts','none');

    robotBase = [ ...
         0.10   0.00;
        -0.10  -0.06;
        -0.10   0.06];
    estado.robotBase = robotBase;
    coordsIniciales  = robotBase + [estado.posX estado.posY];
    estado.robotPatch = patch(ejesAnim, ...
        coordsIniciales(:,1), coordsIniciales(:,2), ...
        [0.2 0.8 0.2], ...
        'HitTest','off','PickableParts','none');

    hold(ejesAnim,'off');
    estado.ejesAnim = ejesAnim;

    panelRutaBtns = uigridlayout(glAnim,[1 2]);
    panelRutaBtns.ColumnWidth = {'1x','1x'};

    botonModoRuta = uibutton(panelRutaBtns,'Text','Modo dibujar ruta', ...
        'ButtonPushedFcn',@callbackModoRuta);
    botonEnviarRuta = uibutton(panelRutaBtns,'Text','Enviar ruta (WAYPOINTS)', ...
        'ButtonPushedFcn',@callbackEnviarRutaWaypoints);

    %===========================
    % 6) PANEL LOG / DEBUG + VISUALIZADOR DE PASOS (fila 2, col 3)
    %===========================
    panelLog = uipanel(gl, ...
        'Title','Registro / Debug + Visualizador de pasos', ...
        'FontWeight','bold');
    panelLog.Layout.Row    = 2;
    panelLog.Layout.Column = 3;

    glLog = uigridlayout(panelLog,[2 1]);
    glLog.RowHeight = {'2x','1x'};

    % 6a) Área de log
    areaLog = uitextarea(glLog, ...
        'Editable','off', ...
        'Value',{'Esperando conexión Bluetooth automática...'});
    estado.areaLog = areaLog;

    % 6b) Panel Visualizador de pasos (solo visual y envío)
    panelProf = uipanel(glLog, ...
        'Title','Visualizador de pasos', ...
        'FontWeight','bold');
    panelProf.Layout.Row    = 2;
    panelProf.Layout.Column = 1;

    glProf = uigridlayout(panelProf,[3 3]);
    glProf.RowHeight   = {30,30,'1x'};
    glProf.ColumnWidth = {80,'1x','1x'};

    % Fila 1: Ts (fijo) y N muestras (solo lectura)
    uilabel(glProf,'Text','Ts (s):','HorizontalAlignment','right');
    campoTs = uieditfield(glProf,'numeric', ...
        'Value',estado.Ts, ...
        'Editable','off');
    campoTs.Layout.Row    = 1;
    campoTs.Layout.Column = 2;

    uilabel(glProf,'Text','N muestras:','HorizontalAlignment','right');
    campoNmuestras = uieditfield(glProf,'numeric', ...
        'Editable','off', ...
        'Value',0);
    campoNmuestras.Layout.Row    = 1;
    campoNmuestras.Layout.Column = 3;

    % Fila 2: COUNT fijo (solo info)
    uilabel(glProf,'Text','COUNT:','HorizontalAlignment','right');
    campoBlock = uieditfield(glProf,'numeric', ...
        'Value',estado.blockSize, ...
        'Editable','off');
    campoBlock.Layout.Row    = 2;
    campoBlock.Layout.Column = 2;

    % Fila 3: Botones Visualizador de pasos
    uilabel(glProf,'Text',''); % espacio
    uilabel(glProf,'Text',''); % espacio

    botonEnviarTray = uibutton(glProf,'Text','Enviar (CMD:TRAY_BLOQUE)', ...
        'ButtonPushedFcn',@callbackEnviarTrayectoriaBloques);
    botonEnviarTray.Layout.Row    = 3;
    botonEnviarTray.Layout.Column = 1;

    botonStart = uibutton(glProf,'Text','CMD:START', ...
        'ButtonPushedFcn',@(~,~) enviarComandoSimple('START'));
    botonStart.Layout.Row    = 3;
    botonStart.Layout.Column = 2;

    % Guardar referencias en estado
    estado.campoTs        = campoTs;
    estado.campoNmuestras = campoNmuestras;
    estado.campoBlockSize = campoBlock;

    ventana.UserData = estado;  % por si quieres acceder desde fuera

    %===========================
    % 7) CONEXIÓN BLUETOOTH AUTOMÁTICA
    %===========================
    agregarLog('Intentando conexión Bluetooth automática...');
    bt = [];
    try
        % Intentar reutilizar objeto 'bt' del workspace base si ya existe
        try
            btExisting = evalin('base','bt');
        catch
            btExisting = [];
        end

        if ~isempty(btExisting) && isa(btExisting,'bluetooth') && isvalid(btExisting)
            bt = btExisting;
            agregarLog('Reutilizando objeto bluetooth existente (bt) del workspace.');
        else
            bt = bluetooth(char(NOMBRE_BT), CANAL_BT);
            assignin('base','bt',bt);
            agregarLog('Creado nuevo objeto bluetooth y asignado a "bt" en el workspace.');
        end

        configureTerminator(bt,"LF");
        configureCallback(bt,"terminator",@callbackLecturaSerial);

        estado.puertoSerial = bt;
        estado.conectado    = true;

        agregarLog(['Conectado por Bluetooth a ' char(NOMBRE_BT) ...
                    ' (canal ' num2str(CANAL_BT) ').']);
    catch ME
        estado.puertoSerial = [];
        estado.conectado    = false;
        agregarLog(['No se pudo conectar automáticamente: ' ME.message]);
    end

    %===========================
    % 8) CALLBACKS
    %===========================

    function callbackLecturaSerial(src,~)
        % Se ejecuta cada vez que llega una línea desde el ESP32.
        try
            linea = strtrim(readline(src));
            if isempty(linea)
                return;
            end

            partes = split(linea, ',');
            if numel(partes) ~= 10
                % Puedes comentar este log si genera mucho ruido
                % agregarLog(['Línea ignorada (esperaba 10 valores): ' char(linea)]);
                return;
            end

            valores = str2double(partes);
            if any(isnan(valores))
                agregarLog(['Línea con NaN: ' char(linea)]);
                return;
            end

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

            estado.campo_ax.Value   = ax_g;
            estado.campo_ay.Value   = ay_g;
            estado.campo_az.Value   = az_g;
            estado.campo_gx.Value   = gx_dps;
            estado.campo_gy.Value   = gy_dps;
            estado.campo_gz.Value   = gz_dps;
            estado.campo_temp.Value = tempC;

            estado.posX      = posX;
            estado.posY      = posY;
            estado.anguloYaw = yawRad;

            actualizarAnimacionRobot();

        catch ME
            agregarLog(['Error en callbackLecturaSerial: ' ME.message]);
        end
    end

    function actualizarAnimacionRobot()
        ejes = estado.ejesAnim;

        if isvalid(estado.trayectoria)
            X = estado.trayectoria.XData;
            Y = estado.trayectoria.YData;

            X(end+1) = estado.posX;
            Y(end+1) = estado.posY;

            if numel(X) > 1000
                X = X(end-999:end);
                Y = Y(end-999:end);
            end

            estado.trayectoria.XData = X;
            estado.trayectoria.YData = Y;
        end

        R = [cos(estado.anguloYaw) -sin(estado.anguloYaw); ...
             sin(estado.anguloYaw)  cos(estado.anguloYaw)];

        coordsRot   = (R * estado.robotBase.').';
        coordsWorld = coordsRot + [estado.posX estado.posY];

        if isvalid(estado.robotPatch)
            estado.robotPatch.XData = coordsWorld(:,1);
            estado.robotPatch.YData = coordsWorld(:,2);
        end

        margen = 0.3;
        xlim(ejes,[estado.posX - margen, estado.posX + margen]);
        ylim(ejes,[estado.posY - margen, estado.posY + margen]);
    end

    function enviarVelocidad(velIzq, velDer)
        if ~estado.conectado || isempty(estado.puertoSerial)
            agregarLog('No hay Bluetooth conectado. No se envió comando VEL.');
            return;
        end

        velIzq = max(min(velIzq, 255), -255);
        velDer = max(min(velDer, 255), -255);

        comando = sprintf('VEL,%d,%d\n', round(velIzq), round(velDer));

        try
            write(estado.puertoSerial, comando, "char");
            agregarLog(['Enviado (manual): ' strtrim(comando)]);
        catch ME
            agregarLog(['Error al enviar comando: ' ME.message]);
        end
    end

    function actualizarVelBase(nuevaVel)
        estado.velBase = nuevaVel;
        agregarLog(['Velocidad base actualizada a ' num2str(nuevaVel)]);
    end

    function actualizarVelGiro(nuevaVel)
        estado.velGiro = nuevaVel;
        agregarLog(['Velocidad de giro actualizada a ' num2str(nuevaVel)]);
    end

    function callbackModoRuta(src,~)
        if ~estado.dibujandoRuta
            estado.dibujandoRuta = true;
            src.Text = 'Terminar dibujo ruta';

            estado.rutaX = [];
            estado.rutaY = [];
            if ~isempty(estado.rutaPlot) && isvalid(estado.rutaPlot)
                delete(estado.rutaPlot);
            end
            estado.rutaPlot = [];

            estado.ejesAnim.ButtonDownFcn = @callbackClickRuta;
            agregarLog('Modo dibujo: haga clic en el plano para añadir puntos.');
        else
            estado.dibujandoRuta = false;
            src.Text = 'Modo dibujar ruta';
            estado.ejesAnim.ButtonDownFcn = [];
            agregarLog('Dibujo de ruta finalizado.');
        end
    end

    function callbackClickRuta(ax,event)
        if ~estado.dibujandoRuta
            return;
        end

        % Punto donde el usuario hizo clic
        cp = event.IntersectionPoint;
        x = cp(1);
        y = cp(2);

        % Si es el PRIMER punto de la ruta, hacemos que la ruta
        % empiece en la posición actual del robot
        if isempty(estado.rutaX)
            estado.rutaX(1) = estado.posX;
            estado.rutaY(1) = estado.posY;
        end

        % Añadimos el nuevo punto fijado por el usuario
        estado.rutaX(end+1) = x; %#ok<AGROW>
        estado.rutaY(end+1) = y; %#ok<AGROW>

        % Actualizamos el dibujo de la ruta
        if isempty(estado.rutaPlot) || ~isvalid(estado.rutaPlot)
            hold(ax,'on');
            estado.rutaPlot = plot(ax, estado.rutaX, estado.rutaY, '--b', ...
                'LineWidth',1.5, ...
                'HitTest','off','PickableParts','none');
            hold(ax,'off');
        else
            estado.rutaPlot.XData = estado.rutaX;
            estado.rutaPlot.YData = estado.rutaY;
        end
    end

    %==== ENVÍO RUTA MODO ORIGINAL (WAYPOINTS) ====%

    function callbackEnviarRutaWaypoints(~,~)
        if ~estado.conectado || isempty(estado.puertoSerial)
            agregarLog('No hay Bluetooth conectado. No se envió ruta (WAYPOINTS).');
            return;
        end

        N = numel(estado.rutaX);
        if N < 2
            agregarLog('Ruta muy corta (mínimo 2 puntos).');
            return;
        end

        try
            comando = sprintf('PATH_START,%d\n', N);
            write(estado.puertoSerial, comando, "char");
            pause(0.01);

            for k = 1:N
                comando = sprintf('WP,%.4f,%.4f\n', estado.rutaX(k), estado.rutaY(k));
                write(estado.puertoSerial, comando, "char");
                pause(0.005);
            end

            write(estado.puertoSerial, "PATH_GO\n", "char");
            agregarLog(['Ruta (WAYPOINTS) enviada al robot con ' num2str(N) ' puntos.']);
        catch ME
            agregarLog(['Error al enviar ruta (WAYPOINTS): ' ME.message]);
        end
    end

    %==== VISUALIZADOR DE PASOS: GENERAR + ENVIAR AUTOMÁTICO ====%

    function generarTrayectoriaInterna()
        % Genera trayX_k, trayY_k automáticamente a partir de la ruta dibujada
        if numel(estado.rutaX) < 2
            error('Debe dibujar primero una ruta (mínimo 2 puntos).');
        end

        Ts = estado.Ts;
        xRuta = estado.rutaX(:);
        yRuta = estado.rutaY(:);

        % Velocidad deseada (m/s) para recorrer la ruta
        vDeseada = 0.05;  % ajustable si lo pide el profesor

        trayX = [];
        trayY = [];

        for i = 1:(numel(xRuta)-1)
            x1 = xRuta(i);
            y1 = yRuta(i);
            x2 = xRuta(i+1);
            y2 = yRuta(i+1);

            dx = x2 - x1;
            dy = y2 - y1;
            L  = hypot(dx,dy);

            if L == 0
                continue;
            end

            t_seg = L / vDeseada;
            n_seg = max(1, ceil(t_seg / Ts));

            for k = 0:(n_seg-1)
                s = k / n_seg;
                trayX(end+1,1) = x1 + s*dx; %#ok<AGROW>
                trayY(end+1,1) = y1 + s*dy; %#ok<AGROW>
            end
        end

        % Añadir el último punto exactamente
        trayX(end+1,1) = xRuta(end);
        trayY(end+1,1) = yRuta(end);

        estado.trayX_k   = trayX;
        estado.trayY_k   = trayY;
        estado.Nmuestras = numel(trayX);

        estado.campoNmuestras.Value = estado.Nmuestras;

        agregarLog(sprintf('Trayectoria (visualizador de pasos) generada: Ts=%.4f s, N=%d.', ...
            Ts, estado.Nmuestras));
    end

    function callbackEnviarTrayectoriaBloques(~,~)
        if ~estado.conectado || isempty(estado.puertoSerial)
            agregarLog('No hay Bluetooth conectado. No se envió trayectoria (CMD:TRAY_BLOQUE).');
            return;
        end

        try
            % 1) Generar trayectoria automáticamente (visualizador de pasos)
            generarTrayectoriaInterna();

        catch ME
            agregarLog(['Error al generar trayectoria: ' ME.message]);
            return;
        end

        Ts        = estado.Ts;
        xk        = estado.trayX_k;
        yk        = estado.trayY_k;
        N         = numel(xk);
        blockSize = estado.blockSize;

        if N < 2
            agregarLog('Trayectoria generada con menos de 2 muestras. No se envía.');
            return;
        end

        try
            % 2) Enviar SET_TS
            write(estado.puertoSerial, "CMD:SET_TS\n", "char");
            cmdTs = sprintf('TS=%.6f\n', Ts);
            write(estado.puertoSerial, cmdTs, "char");
            write(estado.puertoSerial, "END\n", "char");
            pause(0.01);

            % 3) Enviar bloques de trayectoria
            offset = 0;
            while offset < N
                count = min(blockSize, N - offset);

                write(estado.puertoSerial, "CMD:TRAY_BLOQUE\n", "char");

                cmdOffset = sprintf('OFFSET=%d\n', offset);
                write(estado.puertoSerial, cmdOffset, "char");

                cmdCount = sprintf('COUNT=%d\n', count);
                write(estado.puertoSerial, cmdCount, "char");

                xs = xk(offset+1 : offset+count).';
                ys = yk(offset+1 : offset+count).';

                strX = join(string(sprintfc('%.4f', num2cell(xs))), ",");
                strY = join(string(sprintfc('%.4f', num2cell(ys))), ",");

                lineaX = "X=" + strX + "\n";
                lineaY = "Y=" + strY + "\n";

                write(estado.puertoSerial, char(lineaX), "char");
                write(estado.puertoSerial, char(lineaY), "char");
                write(estado.puertoSerial, "END\n", "char");

                offset = offset + count;
                pause(0.01);
            end

            agregarLog(sprintf('Trayectoria enviada en bloques. N=%d, COUNT=%d.', ...
                N, blockSize));

        catch ME
            agregarLog(['Error al enviar trayectoria (CMD:TRAY_BLOQUE): ' ME.message]);
        end
    end

    function enviarComandoSimple(nombre)
        % Envía comandos tipo CMD:START, CMD:PAUSE, CMD:STOP, CMD:ABORT, CMD:HOME
        if ~estado.conectado || isempty(estado.puertoSerial)
            agregarLog(['No hay Bluetooth conectado. No se envió CMD:' nombre '.']);
            return;
        end

        cmd = sprintf('CMD:%s\n', upper(nombre));
        try
            write(estado.puertoSerial, cmd, "char");
            agregarLog(['Enviado ' strtrim(cmd)]);
        catch ME
            agregarLog(['Error al enviar comando ' strtrim(cmd) ': ' ME.message]);
        end
    end

    function agregarLog(texto)
        if isvalid(estado.areaLog)
            v = estado.areaLog.Value;
            if ischar(v) || isstring(v)
                v = cellstr(v);
            end
            v{end+1} = char(texto);
            if numel(v) > 120
                v = v(end-119:end);
            end
            estado.areaLog.Value = v;
        end
    end

end
