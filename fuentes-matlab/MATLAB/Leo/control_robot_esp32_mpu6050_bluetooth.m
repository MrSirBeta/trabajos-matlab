function control_robot_esp32_mpu6050_bluetooth
% GUI_Robot_MPU6050_Leo
% Interfaz gráfica para:
% - Conectarse automáticamente al ESP32 por Bluetooth ("RobotMPU6050", canal 1).
% - Mostrar datos del MPU6050 en tiempo real (panel superior).
% - Control manual del robot por comandos VEL.
% - Dibujar una ruta a mano sobre el plano y enviarla como WAYPOINTS
%   (PATH_START/WP/PATH_GO) para que el robot la siga.
% - Visualizador de pasos (trayectoria muestra a muestra enviada en bloques
%   CMD:TRAY_BLOQUE, generada automáticamente a partir de la ruta).
% - Visualizar la trayectoria real enviada por el ESP32.
%
% El ESP32 puede mandar:
%   10 valores: ax,ay,az,gx,gy,gz,temp,posX,posY,yawRad
%   ó  3 valores: posX,posY,yawRad
% La GUI entiende ambos formatos.

    %===========================
    % 0) CONFIG BLUETOOTH
    %===========================
    NOMBRE_BT = "RobotMPU6050";
    CANAL_BT  = 1;

    %===========================
    % 1) ESTADO COMPARTIDO
    %===========================
    estado.puertoSerial   = [];
    estado.conectado      = false;

    % Velocidades lógicas (PWM) para control manual
    estado.velBase        = 180;
    estado.velGiro        = 160;

    % Pose del robot (se actualiza desde ESP32)
    estado.posX           = 0;
    estado.posY           = 0;
    estado.anguloYaw      = 0;

    % Ruta dibujada por el usuario (waypoints)
    estado.rutaX          = [];
    estado.rutaY          = [];
    estado.rutaPlot       = [];
    estado.dibujandoRuta  = false;

    % Visualizador de pasos (trayectoria muestra a muestra)
    estado.Ts             = 0.005;    % fijo
    estado.trayX_k        = [];
    estado.trayY_k        = [];
    estado.Nmuestras      = 0;
    estado.blockSize      = 200;      % COUNT por bloque
    estado.numPuntosRecibidos = 0;    % contador de muestras recibidas para debug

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
    % 3) PANEL DATOS MPU6050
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
    % 4) PANEL CONTROL MANUAL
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

    % Botón STOP ROUTE / CMD:STOP
    botonStopRuta = uibutton(glCtrl,'Text','STOP ROUTE', ...
        'FontWeight','bold', ...
        'BackgroundColor',[1 0.7 0.7], ...
        'ButtonPushedFcn',@(~,~) enviarComandoSimple('STOP'));
    botonStopRuta.Layout.Row    = 4;
    botonStopRuta.Layout.Column = [1 3];

    %===========================
    % 5) PANEL ANIMACIÓN + RUTA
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
    axis(ejesAnim,[-1 1 -1 1]);     % 2x2 m
    axis(ejesAnim,'equal');
    grid(ejesAnim,'on');
    hold(ejesAnim,'on');

    estado.trayectoria = plot(ejesAnim, estado.posX, estado.posY, ...
        'LineWidth',1,'HitTest','off','PickableParts','none');

    % Triangulito del robot (más pequeño)
    robotBase = [ ...
         0.05   0.00;
        -0.05  -0.03;
        -0.05   0.03];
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
        'ButtonPushedFcn',@callbackEnviarRutaWaypoints); %#ok<NASGU>

    %===========================
    % 6) PANEL LOG + VISUALIZADOR DE PASOS
    %===========================
    panelLog = uipanel(gl, ...
        'Title','Registro / Debug + Visualizador de pasos', ...
        'FontWeight','bold');
    panelLog.Layout.Row    = 2;
    panelLog.Layout.Column = 3;

    glLog = uigridlayout(panelLog,[2 1]);
    glLog.RowHeight = {'2x','1x'};

    % Log
    areaLog = uitextarea(glLog, ...
        'Editable','off', ...
        'Value',{'Esperando conexión Bluetooth automática...'});
    estado.areaLog = areaLog;

    % Subpanel Visualizador de pasos
    panelProf = uipanel(glLog, ...
        'Title','Visualizador de pasos', ...
        'FontWeight','bold');
    panelProf.Layout.Row    = 2;
    panelProf.Layout.Column = 1;

    glProf = uigridlayout(panelProf,[3 3]);
    glProf.RowHeight   = {30,30,'1x'};
    glProf.ColumnWidth = {80,'1x','1x'};

    % ---- Fila 1: Ts y N muestras generadas ----
    uilabel(glProf,'Text','Ts (s):','HorizontalAlignment','right');
    campoTs = uieditfield(glProf,'numeric', ...
        'Value',estado.Ts, ...
        'Editable','off');
    campoTs.Layout.Row    = 1;
    campoTs.Layout.Column = 2;

    uilabel(glProf,'Text','N gen:','HorizontalAlignment','right');
    campoNmuestras = uieditfield(glProf,'numeric', ...
        'Editable','off', ...
        'Value',0);
    campoNmuestras.Layout.Row    = 1;
    campoNmuestras.Layout.Column = 3;

    % ---- Fila 2: COUNT y N recv (debug) ----
    uilabel(glProf,'Text','COUNT:','HorizontalAlignment','right');
    campoBlock = uieditfield(glProf,'numeric', ...
        'Value',estado.blockSize, ...
        'Editable','off');
    campoBlock.Layout.Row    = 2;
    campoBlock.Layout.Column = 2;

    uilabel(glProf,'Text','N recv:','HorizontalAlignment','right');
    campoNrecv = uieditfield(glProf,'numeric', ...
        'Editable','off', ...
        'Value',0);
    campoNrecv.Layout.Row    = 2;
    campoNrecv.Layout.Column = 3;

    % ---- Fila 3: Botones ----
    uilabel(glProf,'Text',''); % espacio col 1 fila 3

    botonEnviarTray = uibutton(glProf,'Text','Enviar (CMD:TRAY_BLOQUE)', ...
        'ButtonPushedFcn',@callbackEnviarTrayectoriaBloques);
    botonEnviarTray.Layout.Row    = 3;
    botonEnviarTray.Layout.Column = 2;

    botonStart = uibutton(glProf,'Text','CMD:START', ...
        'ButtonPushedFcn',@(~,~) enviarComandoSimple('START'));
    botonStart.Layout.Row    = 3;
    botonStart.Layout.Column = 3;

    % Guardar referencias
    estado.campoTs        = campoTs;
    estado.campoNmuestras = campoNmuestras;
    estado.campoBlockSize = campoBlock;
    estado.campoNrecv     = campoNrecv;

    ventana.UserData = estado;

    %===========================
    % 7) CONEXIÓN BLUETOOTH
    %===========================
    agregarLog('Intentando conexión Bluetooth (nuevo objeto)...');
    try
        bt = bluetooth(char(NOMBRE_BT), CANAL_BT);  % siempre nuevo
        agregarLog('Creado nuevo objeto bluetooth (sin reutilizar workspace).');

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
        % Puede llegar:
        % 10 valores: ax,ay,az,gx,gy,gz,temp,posX,posY,yawRad
        %  3 valores: posX,posY,yawRad
        try
            linea = strtrim(readline(src));
            if isempty(linea)
                return;
            end

            partes  = split(linea, ',');
            nval    = numel(partes);
            valores = str2double(partes);

            if any(isnan(valores))
                return;
            end

            % Valores por defecto (mantener anteriores)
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

                estado.campo_ax.Value   = ax_g;
                estado.campo_ay.Value   = ay_g;
                estado.campo_az.Value   = az_g;
                estado.campo_gx.Value   = gx_dps;
                estado.campo_gy.Value   = gy_dps;
                estado.campo_gz.Value   = gz_dps;
                estado.campo_temp.Value = tempC;

            elseif nval == 3
                posX   = valores(1);
                posY   = valores(2);
                yawRad = valores(3);
            else
                return;
            end

            estado.posX      = posX;
            estado.posY      = posY;
            estado.anguloYaw = yawRad;

            % Contador de muestras recibidas
            estado.numPuntosRecibidos = estado.numPuntosRecibidos + 1;
            if isvalid(estado.campoNrecv)
                estado.campoNrecv.Value = estado.numPuntosRecibidos;
            end

            actualizarAnimacionRobot();

        catch ME
            agregarLog(['Error en callbackLecturaSerial: ' ME.message]);
        end
    end

    function actualizarAnimacionRobot()
        ejes = estado.ejesAnim;

        % Trayectoria histórica (hasta 5000 puntos)
        if isvalid(estado.trayectoria)
            X = estado.trayectoria.XData;
            Y = estado.trayectoria.YData;

            X(end+1) = estado.posX;
            Y(end+1) = estado.posY;

            if numel(X) > 5000
                X = X(end-4999:end);
                Y = Y(end-4999:end);
            end

            estado.trayectoria.XData = X;
            estado.trayectoria.YData = Y;
        end

        % Orientación del robot
        R = [cos(estado.anguloYaw) -sin(estado.anguloYaw); ...
             sin(estado.anguloYaw)  cos(estado.anguloYaw)];

        coordsRot   = (R * estado.robotBase.').';
        coordsWorld = coordsRot + [estado.posX estado.posY];

        if isvalid(estado.robotPatch)
            estado.robotPatch.XData = coordsWorld(:,1);
            estado.robotPatch.YData = coordsWorld(:,2);
        end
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

        cp = event.IntersectionPoint;
        x = cp(1);
        y = cp(2);

        % Primer punto anclado en la pose actual
        if isempty(estado.rutaX)
            estado.rutaX(1) = estado.posX;
            estado.rutaY(1) = estado.posY;
        end

        estado.rutaX(end+1) = x; %#ok<AGROW>
        estado.rutaY(end+1) = y; %#ok<AGROW>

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

    %==== ENVÍO RUTA MODO WAYPOINTS ====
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

    %==== VISUALIZADOR DE PASOS ====
    function generarTrayectoriaInterna()
        if numel(estado.rutaX) < 2
            error('Debe dibujar primero una ruta (mínimo 2 puntos).');
        end

        Ts = estado.Ts;
        xRuta = estado.rutaX(:);
        yRuta = estado.rutaY(:);

        vDeseada = 0.05;   % m/s

        trayX = [];
        trayY = [];

        for i = 1:(numel(xRuta)-1)
            x1 = xRuta(i);   y1 = yRuta(i);
            x2 = xRuta(i+1); y2 = yRuta(i+1);

            dx = x2 - x1;
            dy = y2 - y1;
            L  = hypot(dx,dy);
            if L == 0, continue; end

            t_seg = L / vDeseada;
            n_seg = max(1, ceil(t_seg / Ts));

            for k = 0:(n_seg-1)
                s = k / n_seg;
                trayX(end+1,1) = x1 + s*dx; %#ok<AGROW>
                trayY(end+1,1) = y1 + s*dy; %#ok<AGROW>
            end
        end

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
            % SET_TS
            write(estado.puertoSerial, "CMD:SET_TS\n", "char");
            cmdTs = sprintf('TS=%.6f\n', Ts);
            write(estado.puertoSerial, cmdTs, "char");
            write(estado.puertoSerial, "END\n", "char");
            pause(0.01);

            % Bloques TRAY_BLOQUE
            offset = 0;
            while offset < N
                count = min(blockSize, N - offset);

                write(estado.puertoSerial, "CMD:TRAY_BLOQUE\n", "char");

                cmdOffset = sprintf('OFFSET=%d\n', offset);
                write(estado.puertoSerial, cmdOffset, "char");

                cmdCount = sprintf('COUNT=%d\n', count);
                write(estado.puertoSerial, cmdCount, "char");

                xs = xk(offset+1:offset+count).';
                ys = yk(offset+1:offset+count).';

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
