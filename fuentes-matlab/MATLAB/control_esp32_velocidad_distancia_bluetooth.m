

function control_esp32_velocidad_distancia_bluetooth()
    velocidad = 150;  % Valor inicial

    % Conexión Bluetooth
    bt = bluetooth("ESP32 BT Car", 1);
    configureTerminator(bt, "LF");
    flush(bt);

    % Figura principal
    fig = figure('Name', 'Control y Velocidad ESP32', 'Position', [600 100 650 600], ...
                 'KeyPressFcn', @keyPressFcn, 'KeyReleaseFcn', @keyReleaseFcn);

    % --- Controles de movimiento ---
    uicontrol(fig, 'Style', 'pushbutton', 'String', 'W (Adelante)', ...
              'Position', [270 520 100 30], 'Callback', @(~,~)sendCommand('w'));
    uicontrol(fig, 'Style', 'pushbutton', 'String', 'A (Izquierda)', ...
              'Position', [160 480 100 30], 'Callback', @(~,~)sendCommand('a'));
    uicontrol(fig, 'Style', 'pushbutton', 'String', 'S (Atrás)', ...
              'Position', [270 480 100 30], 'Callback', @(~,~)sendCommand('s'));
    uicontrol(fig, 'Style', 'pushbutton', 'String', 'D (Derecha)', ...
              'Position', [380 480 100 30], 'Callback', @(~,~)sendCommand('d'));
    uicontrol(fig, 'Style', 'pushbutton', 'String', 'F (Frenar)', ...
              'Position', [270 440 100 30], 'Callback', @(~,~)sendCommand('f'));

    % --- Slider de velocidad ---
    sliderVel = uicontrol(fig, 'Style', 'slider', 'Min', 0, 'Max', 255, 'Value', velocidad, ...
                          'Position', [160 400 320 20], 'Callback', @sliderCallback);
    hTextVel = uicontrol(fig, 'Style', 'text', 'Position', [490 400 60 20], ...
                         'String', sprintf('%d', velocidad));

    % --- Textos de distancia acumulada ---
    uicontrol(fig, 'Style', 'text', 'Position', [160 370 140 20], 'String', 'Distancia Total Izq (cm):');
    hTextDistIzq = uicontrol(fig, 'Style', 'text', 'Position', [310 370 100 20], 'String', '0.00');

    uicontrol(fig, 'Style', 'text', 'Position', [160 340 140 20], 'String', 'Distancia Total Der (cm):');
    hTextDistDer = uicontrol(fig, 'Style', 'text', 'Position', [310 340 100 20], 'String', '0.00');

    % --- Gráfica de velocidad angular ---
    axesVel = axes(fig, 'Position', [0.1 0.08 0.8 0.2]);
    velLine1 = animatedline('Parent', axesVel, 'Color', 'g', 'DisplayName', 'Velocidad Izq');
    velLine2 = animatedline('Parent', axesVel, 'Color', 'm', 'DisplayName', 'Velocidad Der');
    legend(axesVel, 'show');
    xlabel(axesVel, 'Tiempo (s)');
    ylabel(axesVel, 'Velocidad Angular (rps)');
    grid(axesVel, 'on');
    hold(axesVel, 'on');

    % Inicialización
    startTime = datetime('now');
    keyPressed = '';
    distTotalIzq = 0;
    distTotalDer = 0;
    prevDIzq = NaN;
    prevDDer = NaN;

    % Bucle principal
    while ishandle(fig)
        try
            if bt.NumBytesAvailable > 0
                data = readline(bt);
                expr = "PL(\d+)CL(\d+)DL([\d\.]+)WL([\-\d\.]+)PR(\d+)CR(\d+)DR([\d\.]+)WR([\-\d\.]+)";
                tokens = regexp(data, expr, 'tokens');

                if ~isempty(tokens)
                    t = tokens{1};
                    dIzq = str2double(t{3});
                    wIzq = str2double(t{4});
                    dDer = str2double(t{7});
                    wDer = str2double(t{8});
                    elapsedTime = seconds(datetime('now') - startTime);

                    % Calcular distancia acumulada correctamente
                    if isnan(prevDIzq) || isnan(prevDDer)
                        prevDIzq = dIzq;
                        prevDDer = dDer;
                    else
                        deltaDIzq = dIzq - prevDIzq;
                        deltaDDer = dDer - prevDDer;
                        distTotalIzq = distTotalIzq + deltaDIzq;
                        distTotalDer = distTotalDer + deltaDDer;
                        prevDIzq = dIzq;
                        prevDDer = dDer;

                        % Mostrar distancia acumulada
                        set(hTextDistIzq, 'String', sprintf('%.2f', distTotalIzq));
                        set(hTextDistDer, 'String', sprintf('%.2f', distTotalDer));
                    end

                    % Actualizar gráficas
                    addpoints(velLine1, elapsedTime, wIzq);
                    addpoints(velLine2, elapsedTime, wDer);
                    drawnow limitrate;
                end
            end

            pause(0.05);  % evitar saturar CPU

            % Enviar comando si tecla está presionada
            if ~isempty(keyPressed)
                sendCommand(keyPressed);
            end
        catch e
            warning("Error leyendo datos: %s", e.message);
        end
    end

    clear bt;

    % --- Funciones internas ---
    function sendCommand(cmd)
        if isempty(cmd), return; end
        commandToSend = sprintf('%s%d\n', cmd, velocidad);
        write(bt, commandToSend, "string");
    end

    function sliderCallback(src, ~)
        velocidad = round(src.Value);
        set(hTextVel, 'String', num2str(velocidad));
    end

    function keyPressFcn(~, event)
        k = lower(event.Key);
        if ismember(k, {'w','a','s','d','f'})
            keyPressed = k;
        end
    end

    function keyReleaseFcn(~, ~)
        keyPressed = '';
    end
end
