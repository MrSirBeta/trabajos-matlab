function controlESP32DosEncoders_v2_simple
    velocidad = 128; % velocidad inicial

    try
        btSerial = bluetooth("ESP32 BT Car", 1);
        disp('Conectado a ESP32 via Bluetooth.');
    catch ME
        errordlg(['Error al conectar Bluetooth: ', ME.message]);
        return
    end

    fig = figure('Name', 'Velocidad Angular vs Distancia ESP32', ...
                 'Position', [600 300 700 500], ...
                 'KeyPressFcn', @keyPressFcn, ...
                 'KeyReleaseFcn', @keyReleaseFcn);

    % Botones WASD
    uicontrol('Style', 'pushbutton', 'String', 'W (Adelante)', 'Position', [250 440 100 30], 'Callback', @(~,~)sendCommand('w'));
    uicontrol('Style', 'pushbutton', 'String', 'A (Izquierda)', 'Position', [140 400 100 30], 'Callback', @(~,~)sendCommand('a'));
    uicontrol('Style', 'pushbutton', 'String', 'S (Atrás)', 'Position', [250 400 100 30], 'Callback', @(~,~)sendCommand('s'));
    uicontrol('Style', 'pushbutton', 'String', 'D (Derecha)', 'Position', [360 400 100 30], 'Callback', @(~,~)sendCommand('d'));
    uicontrol('Style', 'pushbutton', 'String', 'F (Frenar)', 'Position', [470 400 100 30], 'Callback', @(~,~)sendCommand('f'));

    % Slider velocidad
    sliderVel = uicontrol('Style', 'slider', 'Min', 0, 'Max', 255, 'Value', velocidad, ...
                          'Position', [150 360 300 20], 'Callback', @sliderCallback);
    hTextVel = uicontrol('Style', 'text', 'Position', [460 360 40 20], 'String', num2str(velocidad));

    % Gráficos: solo dos, velocidad angular vs distancia
    ax1 = subplot(2,1,1);
    hold(ax1, 'on'); grid(ax1, 'on');
    xlabel(ax1, 'Distancia (cm)');
    ylabel(ax1, 'Velocidad Angular (rps)');
    title(ax1, 'Rueda Izquierda');
    plotVelDistIzq = plot(ax1, nan, nan, 'b-', 'LineWidth', 2);

    ax2 = subplot(2,1,2);
    hold(ax2, 'on'); grid(ax2, 'on');
    xlabel(ax2, 'Distancia (cm)');
    ylabel(ax2, 'Velocidad Angular (rps)');
    title(ax2, 'Rueda Derecha');
    plotVelDistDer = plot(ax2, nan, nan, 'r-', 'LineWidth', 2);

    % Datos iniciales
    data.btSerial = btSerial;
    data.velocidad = velocidad;
    data.hTextVel = hTextVel;

    data.distanciaIzq = [];
    data.distanciaDer = [];
    data.velocidadAngularIzq = [];
    data.velocidadAngularDer = [];

    data.pulsosPrevIzq = 0;
    data.pulsosPrevDer = 0;

    data.tPrev = tic; % tiempo anterior

    % Flag para saber si se mueve
    data.moviendose = false;

    % Plots
    data.plotVelDistIzq = plotVelDistIzq;
    data.plotVelDistDer = plotVelDistDer;

    guidata(fig, data);

    % Timer para lectura continua y actualización gráfica
    t = timer('ExecutionMode', 'fixedRate', 'Period', 0.2, ...
              'TimerFcn', @(~,~)leerDatosYGraficar(fig));
    start(t);

    % Funciones auxiliares
    function sendCommand(tecla)
        d = guidata(fig);
        if isempty(d.btSerial) || ~isvalid(d.btSerial)
            disp('Bluetooth no conectado');
            return;
        end
        if tecla == 'f'
            cmd = 'f0';
            d.moviendose = false;
        else
            cmd = [tecla, num2str(d.velocidad)];
            d.moviendose = true;
        end
        writeline(d.btSerial, cmd);
        disp(['Enviado: ', cmd]);
        guidata(fig, d);
    end

    function sliderCallback(src,~)
        d = guidata(fig);
        d.velocidad = round(src.Value);
        d.hTextVel.String = num2str(d.velocidad);
        guidata(fig, d);
    end

    function leerDatosYGraficar(figH)
        d = guidata(figH);

        if isempty(d.btSerial) || ~isvalid(d.btSerial)
            return;
        end

        if d.btSerial.NumBytesAvailable > 0
            line = readline(d.btSerial);
            tokens = regexp(line, 'DL([\d\.]+)DR([\d\.]+)', 'tokens');
            if ~isempty(tokens)
                vals = tokens{1};
                distIzq = str2double(vals{1});
                distDer = str2double(vals{2});

                tNow = toc(d.tPrev);
                dt = tNow;
                d.tPrev = tic;

                PulsosPorRevolucion = 20;
                Diametro_Rueda = 22;
                DistanciaPorPulso = (pi * Diametro_Rueda) / PulsosPorRevolucion;

                pulsosIzq = distIzq / DistanciaPorPulso;
                pulsosDer = distDer / DistanciaPorPulso;

                deltaPulsosIzq = pulsosIzq - d.pulsosPrevIzq;
                deltaPulsosDer = pulsosDer - d.pulsosPrevDer;

                d.pulsosPrevIzq = pulsosIzq;
                d.pulsosPrevDer = pulsosDer;

                velAngularIzq = deltaPulsosIzq / (dt * PulsosPorRevolucion);
                velAngularDer = deltaPulsosDer / (dt * PulsosPorRevolucion);

                if d.moviendose
                    % Agregar datos para graficar
                    d.distanciaIzq(end+1) = distIzq;
                    d.distanciaDer(end+1) = distDer;
                    d.velocidadAngularIzq(end+1) = velAngularIzq;
                    d.velocidadAngularDer(end+1) = velAngularDer;

                    % Actualizar graficas: Velocidad Angular vs Distancia
                    set(d.plotVelDistIzq, 'XData', d.distanciaIzq, 'YData', d.velocidadAngularIzq);
                    set(d.plotVelDistDer, 'XData', d.distanciaDer, 'YData', d.velocidadAngularDer);

                    % Ajustar ejes automáticamente
                    ax1.XLim = [0 max(d.distanciaIzq)+5];
                    ax1.YLim = [min(d.velocidadAngularIzq)-0.1 max(d.velocidadAngularIzq)+0.1];

                    ax2.XLim = [0 max(d.distanciaDer)+5];
                    ax2.YLim = [min(d.velocidadAngularDer)-0.1 max(d.velocidadAngularDer)+0.1];
                end
            end
        end

        guidata(figH, d);
    end

    function keyPressFcn(~, event)
        switch lower(event.Key)
            case 'w', sendCommand('w');
            case 'a', sendCommand('a');
            case 's', sendCommand('s');
            case 'd', sendCommand('d');
            case 'f', sendCommand('f');
        end
    end

    function keyReleaseFcn(~, event)
        keys = {'w','a','s','d'};
        if any(strcmpi(event.Key, keys))
            sendCommand('f');
        end
    end
end
