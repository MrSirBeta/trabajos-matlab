function control_robot_esp32_mma845x_serial
% GUI para controlar robot ESP32 + MMA845x
% - Lee ax, ay, az desde ESP32 (3 valores CSV)
% - Controla motores vía comandos "VEL,vIzq,vDer"
% - Muestra animación 2D estimada basada en aceleración
% - Interfaz idéntica a la versión MPU6050

    %===========================
    % ESTADO COMPARTIDO
    %===========================
    estado.puertoSerial   = [];
    estado.conectado      = false;
    estado.velBase        = 180;
    estado.velGiro        = 160;
    estado.velActualIzq   = 0;
    estado.velActualDer   = 0;
    estado.posX           = 0;
    estado.posY           = 0;
    estado.tUltimoIMU     = [];
    estado.velX           = 0;
    estado.velY           = 0;
    estado.factorVelLineal = 0.002;

    %===========================
    % GUI PRINCIPAL
    %===========================
    ventana = uifigure('Name','Control Robot MMA845x - ESP32',...
                       'Position',[100 100 900 450]);
    gl = uigridlayout(ventana,[2 3]);
    gl.RowHeight   = {'1x','2x'};
    gl.ColumnWidth = {'1x','1x','1x'};

    % Panel conexión
    panelConexion = uipanel(gl,'Title','Conexión Serial','FontWeight','bold');
    panelConexion.Layout.Row=1; panelConexion.Layout.Column=1;
    glCon = uigridlayout(panelConexion,[3 2]);
    uilabel(glCon,'Text','Puerto COM:');
    campoPuerto = uieditfield(glCon,'text','Value','COM6');
    uilabel(glCon,'Text','Baudrate:');
    campoBaudios = uieditfield(glCon,'numeric','Value',115200);
    botonConectar = uibutton(glCon,'Text','Conectar','ButtonPushedFcn',@callbackConectar);
    botonDesconectar = uibutton(glCon,'Text','Desconectar','Enable','off','ButtonPushedFcn',@callbackDesconectar);
    botonConectar.Layout.Row=3; botonDesconectar.Layout.Row=3;
    botonConectar.Layout.Column=1; botonDesconectar.Layout.Column=2;

    % Panel datos
    panelDatos = uipanel(gl,'Title','Datos MMA845x','FontWeight','bold');
    panelDatos.Layout.Row=1; panelDatos.Layout.Column=[2 3];
    glDatos = uigridlayout(panelDatos,[3 2]);
    uilabel(glDatos,'Text','ax (g):'); estado.campo_ax = uieditfield(glDatos,'numeric','Editable','off');
    uilabel(glDatos,'Text','ay (g):'); estado.campo_ay = uieditfield(glDatos,'numeric','Editable','off');
    uilabel(glDatos,'Text','az (g):'); estado.campo_az = uieditfield(glDatos,'numeric','Editable','off');

    % Panel control motores
    panelControl = uipanel(gl,'Title','Control Robot - L298N','FontWeight','bold');
    panelControl.Layout.Row=2; panelControl.Layout.Column=1;
    glCtrl = uigridlayout(panelControl,[3 3]);
    botonFWD = uibutton(glCtrl,'Text','FWD','FontWeight','bold','ButtonPushedFcn',@(~,~)enviarVelocidad(estado.velBase,estado.velBase));
    botonLEFT= uibutton(glCtrl,'Text','LEFT','FontWeight','bold','ButtonPushedFcn',@(~,~)enviarVelocidad(-estado.velGiro,estado.velGiro));
    botonSTOP= uibutton(glCtrl,'Text','STOP','FontWeight','bold','BackgroundColor',[1 0.5 0.5],'ButtonPushedFcn',@(~,~)enviarVelocidad(0,0));
    botonRIGHT=uibutton(glCtrl,'Text','RIGHT','FontWeight','bold','ButtonPushedFcn',@(~,~)enviarVelocidad(estado.velGiro,-estado.velGiro));
    botonBWD = uibutton(glCtrl,'Text','BWD','FontWeight','bold','ButtonPushedFcn',@(~,~)enviarVelocidad(-estado.velBase,-estado.velBase));
    botonFWD.Layout.Row=1; botonFWD.Layout.Column=2;
    botonLEFT.Layout.Row=2; botonLEFT.Layout.Column=1;
    botonSTOP.Layout.Row=2; botonSTOP.Layout.Column=2;
    botonRIGHT.Layout.Row=2; botonRIGHT.Layout.Column=3;
    botonBWD.Layout.Row=3; botonBWD.Layout.Column=2;

    % Panel animación
    panelAnim = uipanel(gl,'Title','Animación 2D (estimada)','FontWeight','bold');
    panelAnim.Layout.Row=2; panelAnim.Layout.Column=2;
    ejes = uiaxes(panelAnim,'Position',[20 20 260 180]);
    axis(ejes,[-1 1 -1 1]); grid(ejes,'on'); hold(ejes,'on'); axis(ejes,'equal');
    estado.trayectoria = plot(ejes,0,0,'LineWidth',1);
    estado.robotPatch = patch(ejes,[0.15 -0.15 -0.15],[0 -0.1 0.1],[0.2 0.8 0.2]);
    estado.ejesAnim = ejes;

    % Panel log
    panelLog = uipanel(gl,'Title','Registro / Debug','FontWeight','bold');
    panelLog.Layout.Row=2; panelLog.Layout.Column=3;
    estado.areaLog = uitextarea(panelLog,'Value',{'Esperando conexión...'},'Editable','off');

    %=================================================
    % CALLBACKS
    %=================================================
    function callbackConectar(~,~)
        if estado.conectado, agregarLog('Ya conectado.'); return; end
        try
            ps = serialport(strtrim(campoPuerto.Value),campoBaudios.Value);
            configureTerminator(ps,'LF');
            configureCallback(ps,'terminator',@callbackLecturaSerial);
            estado.puertoSerial = ps; estado.conectado=true;
            botonConectar.Enable='off'; botonDesconectar.Enable='on';
            agregarLog('Conectado correctamente.');
        catch ME
            agregarLog(['Error: ' ME.message]);
        end
    end

    function callbackDesconectar(~,~)
        if ~estado.conectado, agregarLog('No hay conexión.'); return; end
        try
            configureCallback(estado.puertoSerial,'off');
            clear estado.puertoSerial;
        end
        estado.conectado=false;
        botonConectar.Enable='on'; botonDesconectar.Enable='off';
        agregarLog('Desconectado.');
    end

    function callbackLecturaSerial(src,~)
        try
            linea = strtrim(readline(src));
            if isempty(linea), return; end
            partes = split(linea,',');
            if numel(partes) ~= 3
                agregarLog(['Línea ignorada: ' linea]); return;
            end
            vals = str2double(partes);
            if any(isnan(vals)), return; end
            ax=vals(1); ay=vals(2); az=vals(3);
            estado.campo_ax.Value=ax; estado.campo_ay.Value=ay; estado.campo_az.Value=az;
            actualizarAnimacion(ax,ay);
        catch ME
            agregarLog(['Error lectura: ' ME.message]);
        end
    end

    function actualizarAnimacion(ax,ay)
        % Estima desplazamiento a partir de aceleración
        tAhora = now;
        if isempty(estado.tUltimoIMU)
            estado.tUltimoIMU = tAhora; return;
        end
        dt = (tAhora - estado.tUltimoIMU)*24*3600;
        estado.tUltimoIMU = tAhora;
        if dt<=0 || dt>1, return; end

        % Integración simple (a -> v -> x)
        estado.velX = estado.velX + ax*9.81*dt;
        estado.velY = estado.velY + ay*9.81*dt;
        estado.posX = estado.posX + estado.velX*dt*estado.factorVelLineal;
        estado.posY = estado.posY + estado.velY*dt*estado.factorVelLineal;

        % Actualizar gráfico
        X=[estado.trayectoria.XData estado.posX];
        Y=[estado.trayectoria.YData estado.posY];
        estado.trayectoria.XData=X; estado.trayectoria.YData=Y;
        estado.robotPatch.XData=[estado.posX+0.15 estado.posX-0.15 estado.posX-0.15];
        estado.robotPatch.YData=[estado.posY estado.posY-0.1 estado.posY+0.1];
        xlim(ejes,[estado.posX-0.5 estado.posX+0.5]);
        ylim(ejes,[estado.posY-0.5 estado.posY+0.5]);
    end

    function enviarVelocidad(vIzq,vDer)
        if ~estado.conectado, agregarLog('No conectado.'); return; end
        cmd = sprintf('VEL,%d,%d\n',round(vIzq),round(vDer));
        try
            write(estado.puertoSerial,cmd,'string');
            agregarLog(['Enviado: ' cmd]);
            estado.velActualIzq=vIzq; estado.velActualDer=vDer;
        catch ME
            agregarLog(['Error envío: ' ME.message]);
        end
    end

    function agregarLog(txt)
        v=estado.areaLog.Value;
        if ischar(v), v={v}; end
        v{end+1}=txt;
        if numel(v)>80, v=v(end-79:end); end
        estado.areaLog.Value=v;
    end
end
