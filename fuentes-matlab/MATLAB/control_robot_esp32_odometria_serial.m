function control_robot_esp32_odometria_serial()
    % ---------------- Parámetros ----------------
    Diametro_Rueda = 22; % cm
    PulsosPorRevolucion = 20;
    DistanciaPorPulso = (pi * Diametro_Rueda) / PulsosPorRevolucion;

    % Crear conexión serial (ajusta el puerto COM y la velocidad)
    puerto = 'COM6';         % <-- CAMBIA esto por tu puerto Bluetooth o USB
    velocidad = 115200;
    disp('Conectando al ESP32...');
    device = serialport(puerto, velocidad);

    flush(device); % Limpiar buffer

    % Variables globales
    contador_pulsos_global = 0;
    cmd_control = false;
    dist_objetivo_global = 0;
    tiempo_inicial_global = 0;
    
    % ---------------- GUI ----------------
    fig = figure('Name','Control Motor con Encoder','Position',[500 300 400 220]);

    uicontrol('Style','text','String','Sentido:','Position',[20 170 50 20],'FontSize',10,'HorizontalAlignment','left');
    popupSentido = uicontrol('Style','popupmenu','String',{'Adelante','Atras','Detener'},'Position',[80 170 100 25],'FontSize',10);

    uicontrol('Style','text','String','Distancia (cm):','Position',[200 170 100 20],'FontSize',10,'HorizontalAlignment','left');
    editDist = uicontrol('Style','edit','Position',[300 170 80 25],'FontSize',10,'String','0');

    btnEnviar = uicontrol('Style','pushbutton','String','Enviar','Position',[150 120 100 30], ...
                         'FontSize',12,'Callback',@procesarComando);

    txtStatus = uicontrol('Style','text','Position',[20 20 360 80],'FontSize',10,'HorizontalAlignment','left');

    % Timer para leer respuesta del ESP32 cada 0.1 segundos
    t = timer('ExecutionMode','fixedRate','Period',0.1,'TimerFcn',@leerRespuesta);
    start(t);
    
    % ----------- Callback: Enviar comando al ESP32 -------------
    function procesarComando(~,~)
        opciones = popupSentido.String;
        idx = popupSentido.Value;
        comando = opciones{idx};
        distancia = str2double(editDist.String);
        if isnan(distancia)
            distancia = 0;
        end

        switch comando
            case 'Adelante'
                if distancia > 0
                    cmd = sprintf("Adelante %.2f\n", distancia);
                    write(device, cmd, "string");
                    updateStatus("Comando enviado: " + cmd);
                else
                    updateStatus('Ingrese una distancia válida para Adelante.');
                end
            case 'Atras'
                if distancia > 0
                    cmd = sprintf("Atras %.2f\n", distancia);
                    write(device, cmd, "string");
                    updateStatus("Comando enviado: " + cmd);
                else
                    updateStatus('Ingrese una distancia válida para Atras.');
                end
            case 'Detener'
                cmd = "Detener\n";
                write(device, cmd, "string");
                updateStatus("Comando enviado: Detener");
        end
    end

    % ----------- Leer respuesta del ESP32 en tiempo real -------------
    function leerRespuesta(~,~)
        while device.NumBytesAvailable > 0
            linea = readline(device);
            updateStatus(strtrim(linea));
        end
    end

    % ----------- Actualizar texto en GUI -------------
    function updateStatus(msg)
        txtStatus.String = msg;
        disp(msg);
    end

    % ----------- Cierre ordenado -------------
    fig.CloseRequestFcn = @(~,~)cleanup();
    function cleanup()
        stop(t); delete(t);
        if isvalid(device)
            clear device;
        end
        delete(fig);
        disp('Conexión cerrada.');
    end
end
